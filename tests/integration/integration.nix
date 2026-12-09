{ backend, matrixFixture ? null, postgresFixture ? null }:
let
  matrixCommand = if matrixFixture == null then "python3 /etc/commonground-matrix-test.py" else "${matrixFixture}/tor-route-probe/run-messaging-fixture";
  postgresCommand = if postgresFixture == null then "true" else "runuser -u commonground -- ${postgresFixture}/bin/commonground-postgres-fixture";
in {

  name = if matrixFixture == null then "commonground-full-server-integration" else "commonground-sdk-server-integration";
  nodes = {
    server = { pkgs, ... }: {
      imports = [ ../../nix/server/default.nix ../../nix/server/backend-service.nix ];
      commonground.server.matrixServerName = "commonground.test";
      commonground.backend.package = backend;
      system.stateVersion = "26.05";
      virtualisation.memorySize = 3072;
      virtualisation.cores = 2;
      environment.systemPackages = [ pkgs.curl pkgs.python3 ];
      environment.etc."commonground-matrix-test.py".source = ./matrix-test.py;
      # Fictional test-only shared secret, never imported by the common module.
      services.matrix-synapse.extraConfigFiles = [
        (pkgs.writeText "fixture-registration.yaml" ''
          registration_shared_secret: "fixture-only-not-a-production-secret"
        '')
      ];
      services.matrix-synapse.enableRegistrationScript = true;
    };
    observer = { pkgs, ... }: {
      environment.systemPackages = [ pkgs.curl ];
    };
  };
  testScript = ''
    start_all()
    server.wait_for_unit("postgresql.service")
    server.wait_for_unit("postgresql-setup.service")
    server.wait_for_unit("matrix-synapse.service")
    server.wait_until_succeeds("curl --fail http://127.0.0.1:8008/_matrix/client/versions")
    observer.wait_for_unit("network.target")
    server.wait_for_unit("commonground-backend.service")
    server.wait_until_succeeds("curl --fail http://127.0.0.1:8080/ready | grep -Fx ready")

    with subtest("separate peer-authenticated databases"):
        server.succeed("runuser -u commonground -- psql -v ON_ERROR_STOP=1 -d commonground -c 'SELECT 1'")
        server.succeed("runuser -u matrix-synapse -- psql -v ON_ERROR_STOP=1 -d matrix-synapse -c 'SELECT 1'")
        server.fail("runuser -u commonground -- psql -d matrix-synapse -c 'SELECT 1'")
        server.fail("runuser -u matrix-synapse -- psql -d commonground -c 'SELECT 1'")
        server.fail("pg_isready -h 127.0.0.1 -p 5432")

    with subtest("raw Matrix endpoint not accessible from another machine"):
        observer.fail("curl --connect-timeout 3 --max-time 5 --fail http://server:8008/_matrix/client/versions")
        observer.fail("curl --connect-timeout 3 --max-time 5 http://server:5432/")

    with subtest("fixture users, private room and real message delivery"):
        server.succeed("matrix-synapse-register_new_matrix_user -u alice -p fixture-alice-password --no-admin")
        server.succeed("matrix-synapse-register_new_matrix_user -u bob -p fixture-bob-password --no-admin")
        server.succeed("matrix-synapse-register_new_matrix_user -u charlie -p fixture-charlie-password --no-admin")
        server.succeed("${matrixCommand} create")

    ${if postgresFixture != null then ''with subtest("SQLDelight PostgreSQL generated queries, atomic event and rollback"):
        server.succeed("${postgresCommand} create")
    '' else ""}
    with subtest("message history survives service restart"):
        server.succeed("systemctl restart postgresql.service")
        server.succeed("systemctl restart matrix-synapse.service")
        server.wait_until_succeeds("curl --fail http://127.0.0.1:8008/_matrix/client/versions")
        server.succeed("${matrixCommand} verify")
        ${if postgresFixture != null then ''server.succeed("${postgresCommand} verify")'' else "pass"}
        server.succeed("systemctl restart postgresql-setup.service")
        server.succeed("runuser -u commonground -- psql -v ON_ERROR_STOP=1 -d commonground -c 'SELECT 1'")
        server.fail("runuser -u matrix-synapse -- psql -d commonground -c 'SELECT 1'")
        server.fail("runuser -u commonground -- psql -d matrix-synapse -c 'SELECT 1'")
    with subtest("backend health, readiness, network isolation and recovery"):
        server.wait_for_unit("commonground-backend.service")
        server.wait_until_succeeds("curl --fail http://127.0.0.1:8080/health | grep -Fx ok")
        server.wait_until_succeeds("curl --fail http://127.0.0.1:8080/ready | grep -Fx ready")
        observer.wait_for_unit("network.target")
        observer.succeed("getent hosts server")
        observer.fail("curl --connect-timeout 3 --max-time 5 http://server:8080/health")
        server.fail("curl --fail http://127.0.0.1:8080/_matrix/client/versions")
        server.succeed("systemctl stop matrix-synapse.service")
        server.wait_until_succeeds("curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8080/ready | grep -Fx 503")
        server.succeed("curl --fail http://127.0.0.1:8080/health | grep -Fx ok")
        server.succeed("systemctl start matrix-synapse.service")
        server.wait_until_succeeds("curl --fail http://127.0.0.1:8080/ready | grep -Fx ready")
  '';
}
