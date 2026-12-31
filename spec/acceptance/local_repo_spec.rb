# frozen_string_literal: true

require 'spec_helper_acceptance'
require 'json'

describe 'local repository workflow' do
  let(:arch) { fact('os.architecture') }

  after(:all) do
    apply_manifest('class { "aptly::serve": ensure => stopped } class { "aptly::api": ensure => stopped }', catch_failures: true)
    shell('aptly publish drop bookworm example', acceptable_exit_codes: [0, 1])
    shell('aptly snapshot drop example-snap', acceptable_exit_codes: [0, 1])
    shell('aptly snapshot drop example-empty', acceptable_exit_codes: [0, 1])
    shell('aptly repo drop example', acceptable_exit_codes: [0, 1])
    shell('aptly repo drop class-repo', acceptable_exit_codes: [0, 1])
  end

  context 'with aptly::repo and aptly::snapshot' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        include apt
        class { 'aptly':
          repo        => false,
          aptly_repos => {
            'class-repo' => { 'comment' => 'Declared through aptly_repos' },
          },
        }
        aptly::repo { 'example':
          architectures => [$facts['os']['architecture']],
          comment       => 'Example repo',
          component     => 'contrib',
          distribution  => 'bookworm',
        }
        aptly::snapshot { 'example-empty': }
        aptly::snapshot { 'example-snap':
          repo    => 'example',
          require => Aptly::Repo['example'],
        }
        PUPPET
      end
    end

    describe command('aptly repo show example') do
      its(:stdout) { is_expected.to match %r{^Comment: Example repo$} }
      its(:stdout) { is_expected.to match %r{^Default Distribution: bookworm$} }
      its(:stdout) { is_expected.to match %r{^Default Component: contrib$} }
    end

    describe command('aptly repo show class-repo') do
      its(:stdout) { is_expected.to match %r{^Comment: Declared through aptly_repos$} }
    end

    describe command('aptly snapshot show example-empty') do
      its(:exit_status) { is_expected.to eq 0 }
    end

    describe command('aptly snapshot show example-snap') do
      its(:stdout) { is_expected.to match %r{^  example \[local\]$} }
    end
  end

  context 'with aptly::serve' do
    before(:all) do
      shell("aptly publish snapshot -skip-signing -architectures=#{fact('os.architecture')} example-snap example")
    end

    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        class { 'aptly::serve':
          listen => '127.0.0.1:8080',
        }
        PUPPET
      end
    end

    describe service('aptly-serve') do
      it { is_expected.to be_enabled }
      it { is_expected.to be_running }
    end

    describe 'published repository' do
      it 'is served over HTTP' do
        retry_on(default, 'curl -sf http://127.0.0.1:8080/example/dists/bookworm/Release', max_retries: 10, retry_interval: 1)
        expect(shell('curl -sf http://127.0.0.1:8080/example/dists/bookworm/Release').stdout).to match(%r{^Components: contrib$})
      end
    end
  end

  context 'with aptly::api' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        class { 'aptly::serve':
          ensure => stopped,
        }
        -> class { 'aptly::api':
          listen => '127.0.0.1:8080',
        }
        PUPPET
      end
    end

    describe service('aptly-serve') do
      it { is_expected.not_to be_running }
    end

    describe service('aptly-api') do
      it { is_expected.to be_enabled }
      it { is_expected.to be_running }
    end

    describe 'API' do
      it 'lists the repositories' do
        retry_on(default, 'curl -sf http://127.0.0.1:8080/api/version', max_retries: 10, retry_interval: 1)
        repos = JSON.parse(shell('curl -sf http://127.0.0.1:8080/api/repos').stdout).map { |r| r['Name'] }
        expect(repos).to contain_exactly('class-repo', 'example')
      end
    end
  end
end
