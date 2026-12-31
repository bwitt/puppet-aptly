#
# @summary Install and configure Aptly's API Service
#
# @param ensure Ensure to pass on to service type
# @param user User to run the service as.
# @param group Group to run the service as.
# @param listen What IP/port to listen on for API requests.
# @param log Enable or disable Upstart logging.
# @param enable_cli_and_http Enable concurrent use of command line (CLI) and HTTP APIs with the same Aptly root.
# @param config_file Absolute path to the Aptly configuration file.
#
class aptly::api (
  Enum['stopped','running'] $ensure = running,
  String[1] $user                   = 'root',
  String[1] $group                  = 'root',
  Pattern['^([0-9.]*:[0-9]+$|unix:)'] $listen = ':8080',
  Enum['none','log'] $log           = 'none',
  Boolean $enable_cli_and_http      = false,
  Stdlib::Absolutepath $config_file = '/etc/aptly.conf',
) {
  $description = 'Aptly-api'
  $exec_start  = $enable_cli_and_http ? {
    true    => "/usr/bin/aptly api serve -listen=${listen} -no-lock -config=${config_file}",
    default => "/usr/bin/aptly api serve -listen=${listen} -config=${config_file}",
  }

  systemd::unit_file { 'aptly-api.service':
    content => template('aptly/etc/aptly.service.systemd.erb'),
    active  => $ensure == 'running',
    enable  => true,
  }
}
