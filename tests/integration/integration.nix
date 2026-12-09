{
  name = "commonground-server-integration";
  nodes = {
    server = { pkgs, ... }: {
      imports = [ ../../nix/server/default.nix ];
      commonground.server.matrixServerName = "commonground.test";
      system.stateVersion = "26.05";
      virtualisation.memorySize = 2048;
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
        server.succeed("python3 /etc/commonground-matrix-test.py create")

    with subtest("message history survives service restart"):
        server.succeed("systemctl restart postgresql.service")
        server.succeed("systemctl restart matrix-synapse.service")
        server.wait_until_succeeds("curl --fail http://127.0.0.1:8008/_matrix/client/versions")
        server.succeed("python3 /etc/commonground-matrix-test.py verify")
        server.succeed("systemctl restart postgresql-setup.service")
        server.succeed("runuser -u commonground -- psql -v ON_ERROR_STOP=1 -d commonground -c 'SELECT 1'")
        server.fail("runuser -u matrix-synapse -- psql -d commonground -c 'SELECT 1'")
        server.fail("runuser -u commonground -- psql -d matrix-synapse -c 'SELECT 1'")
  '';
}
