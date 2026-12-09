{ backend }:
{
  name = "commonground-backend-integration";
  nodes = {
    server = { pkgs, ... }: {
      imports = [ ../../nix/server/default.nix ../../nix/server/backend-service.nix ];
      commonground.server.matrixServerName = "commonground.test";
      commonground.backend.package = backend;
      system.stateVersion = "26.05";
      virtualisation.memorySize = 3072;
      virtualisation.cores = 2;
      environment.systemPackages = [ pkgs.curl ];
    };
    observer = { pkgs, ... }: {
      environment.systemPackages = [ pkgs.curl ];
    };
  };
  testScript = ''
    start_all()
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
