# frozen_string_literal: true

require 'spec_helper_acceptance'

describe 'aptly_mirror' do
  before(:all) do
    apply_manifest('include apt; include aptly', catch_failures: true)
  end

  context 'when creating a mirror' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        aptly_mirror { 'aptly-release':
          url               => 'http://repo.aptly.info',
          distribution      => 'squeeze',
          component         => 'main',
          architectures     => $facts['os']['architecture'],
          ignore_signatures => true,
        }
        PUPPET
      end
    end

    describe command('aptly mirror show aptly-release') do
      its(:stdout) { is_expected.to match %r{^Archive Root URL: http://repo.aptly.info/$} }
      its(:stdout) { is_expected.to match %r{^Components: main$} }
      its(:stdout) { is_expected.to match %r{^Download Sources: no$} }
    end
  end

  context 'when enabling editable options' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        aptly_mirror { 'aptly-release':
          url               => 'http://repo.aptly.info',
          distribution      => 'squeeze',
          with_sources      => true,
          filter            => 'aptly',
          ignore_signatures => true,
        }
        PUPPET
      end
    end

    describe command('aptly mirror show aptly-release') do
      its(:stdout) { is_expected.to match %r{^Components: main$} }
      its(:stdout) { is_expected.to match %r{^Download Sources: yes$} }
      its(:stdout) { is_expected.to match %r{^Filter: aptly$} }
    end
  end

  context 'when disabling editable options' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        aptly_mirror { 'aptly-release':
          url               => 'http://repo.aptly.info',
          distribution      => 'squeeze',
          with_sources      => false,
          filter            => '',
          ignore_signatures => true,
        }
        PUPPET
      end
    end

    describe command('aptly mirror show aptly-release') do
      its(:stdout) { is_expected.to match %r{^Download Sources: no$} }
      its(:stdout) { is_expected.not_to match %r{^Filter:} }
    end
  end

  context 'when changing the url' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        aptly_mirror { 'debian':
          url               => 'http://deb.debian.org/debian',
          distribution      => 'bookworm',
          component         => 'main',
          architectures     => $facts['os']['architecture'],
          ignore_signatures => true,
        }
        PUPPET
      end
    end

    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        aptly_mirror { 'debian':
          url               => 'http://ftp.debian.org/debian',
          distribution      => 'bookworm',
          component         => 'main',
          architectures     => $facts['os']['architecture'],
          ignore_signatures => true,
        }
        PUPPET
      end
    end

    describe command('aptly mirror show debian') do
      its(:stdout) { is_expected.to match %r{^Archive Root URL: http://ftp.debian.org/debian/$} }
    end
  end

  context 'when removing mirrors' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        aptly_mirror { ['aptly-release', 'debian']:
          ensure => absent,
        }
        PUPPET
      end
    end

    describe command('aptly mirror list -raw') do
      its(:stdout) { is_expected.not_to match %r{^(aptly-release|debian)$} }
    end
  end
end
