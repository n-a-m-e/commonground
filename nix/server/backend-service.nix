# Internal backend service; import alongside nixosModules.server.
{ config, lib, ... }:
{
  options.commonground.backend.package = lib.mkOption {
    type = lib.types.package;
    description = "CommonGround backend package.";
  };

  config.systemd.services.commonground-backend = {
    description = "CommonGround Ktor backend";
    wantedBy = [ "multi-user.target" ];
    after = [ "postgresql.service" "postgresql-setup.service" "matrix-synapse.service" ];
    requires = [ "postgresql-setup.service" ];
    # Follow deliberate database/setup restarts, without bypassing the ACL gate.
    partOf = [ "postgresql.service" "postgresql-setup.service" ];
    wants = [ "postgresql.service" "matrix-synapse.service" ];
    environment = {
      CG_BIND_HOST = "127.0.0.1";
      CG_PORT = "8080";
    };
    serviceConfig = {
      ExecStart = "${config.commonground.backend.package}/bin/commonground-server";
      User = "commonground";
      Group = "commonground";
      Restart = "on-failure";
      SuccessExitStatus = [ 143 ]; # JVM shutdown after SIGTERM
      NoNewPrivileges = true;
      PrivateTmp = true;
      PrivateDevices = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectControlGroups = true;
      RestrictAddressFamilies = [ "AF_UNIX" "AF_INET" "AF_INET6" ];
      CapabilityBoundingSet = "";
      UMask = "0077";
    };
  };
}
