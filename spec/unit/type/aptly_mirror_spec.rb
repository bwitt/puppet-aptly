# frozen_string_literal: true

require 'spec_helper'
require 'puppet/type/aptly_mirror'

describe 'the aptly_mirror type' do
  it 'loads' do
    expect(Puppet::Type.type(:aptly_mirror)).not_to be_nil
  end

  context 'when converted to a RAL resource', type: :host do
    let(:pre_condition) do
      <<-PUPPET
      aptly_mirror { 'example':
        url          => 'http://repo.example.com/',
        distribution => 'bookworm',
      }
      PUPPET
    end

    it { is_expected.to compile.with_all_deps }
  end
end
