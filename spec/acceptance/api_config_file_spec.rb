# frozen_string_literal: true

require 'spec_helper_acceptance'

describe 'aptly::api with custom config_file' do
  it_behaves_like 'an idempotent resource' do
    let(:manifest) do
      <<-PUPPET
      include apt
      file { '/etc/aptly-api.conf':
        ensure  => file,
        content => { 'rootDir' => '/var/lib/aptly-api' }.stdlib::to_json_pretty,
      }
      -> class { 'aptly':
        repo => false,
      }
      -> class { 'aptly::api':
        listen              => '127.0.0.1:8081',
        config_file         => '/etc/aptly-api.conf',
        enable_cli_and_http => true,
      }
      PUPPET
    end
  end

  describe 'creating a repo through the API' do
    it 'uses the configured root directory' do
      retry_on(default, 'curl -sf http://127.0.0.1:8081/api/version', max_retries: 10, retry_interval: 1)
      shell(%(curl -sf -X POST -H 'Content-Type: application/json' --data '{"Name": "api-repo"}' http://127.0.0.1:8081/api/repos))
      expect(shell('aptly -config /etc/aptly-api.conf repo list -raw').stdout).to match(%r{^api-repo$})
    end
  end

  # Stop the service so it doesn't interfere with other tests
  it_behaves_like 'an idempotent resource' do
    let(:manifest) do
      <<-PUPPET
      class { 'aptly::api':
        ensure      => stopped,
        listen      => '127.0.0.1:8081',
        config_file => '/etc/aptly-api.conf',
      }
      PUPPET
    end
  end
end
