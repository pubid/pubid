# frozen_string_literal: true

# The constraint rides the engine-linked 1.7 line: the engine version
# moved to 1.7 (parsanol 1.7.1.1 is the current release) and the
# engine-linked runtime gems keep the `{engine-semver}.{runtime-digit}`
# shape (e.g. 1.7.1.1), so the pessimistic constraint `~> 1.7` takes the
# 1.7.x.y runtimes (the engine and runtime digits float within 1.7) and
# refuses the 1.5.x.y graduation line the fleet has left.
RSpec.describe "pubid.gemspec parsanol dependency" do
  let(:requirement) do
    gemspec = Gem::Specification.load(
      File.expand_path("../../pubid.gemspec", __dir__),
    )
    gemspec.runtime_dependencies.find { |d| d.name == "parsanol" }.requirement
  end

  %w[1.7.0.0 1.7.1.0 1.7.1.1 1.7.99.9].each do |version|
    it "accepts the engine-linked 1.7 runtime #{version}" do
      expect(requirement).to be_satisfied_by(Gem::Version.new(version))
    end
  end

  %w[1.5.0.0 1.5.43 1.6.2.0].each do |version|
    it "rejects the previous engine line #{version}" do
      expect(requirement).not_to be_satisfied_by(Gem::Version.new(version))
    end
  end

  %w[1.3.151 1.3.149 1.3.122 1.3.62 1.3.109 1.3.110 1.3.112 1.3.114].each do |version|
    it "rejects the legacy-line release #{version}" do
      expect(requirement).not_to be_satisfied_by(Gem::Version.new(version))
    end
  end
end
