# frozen_string_literal: true

RSpec.describe "pubid.gemspec parsanol dependency" do
  let(:requirement) do
    gemspec = Gem::Specification.load(
      File.expand_path("../../pubid.gemspec", __dir__),
    )
    gemspec.runtime_dependencies.find { |d| d.name == "parsanol" }.requirement
  end

  %w[1.8.36.0 1.8.39.0 1.8.41.0 1.8.99.9 1.9.0.0].each do |version|
    it "accepts the runtime #{version}" do
      expect(requirement).to be_satisfied_by(Gem::Version.new(version))
    end
  end

  {
    "drops captures after warm-up (parsanol-rs#1157)" =>
      %w[1.8.29.0 1.8.31.0 1.8.33.0 1.8.33.1 1.8.35.0],
    "belongs to a previous engine line" =>
      %w[1.3.122 1.3.151 1.5.0.0 1.5.43 1.6.2.0 1.7.1.1],
  }.each do |reason, versions|
    versions.each do |version|
      it "rejects #{version}, which #{reason}" do
        expect(requirement).not_to be_satisfied_by(Gem::Version.new(version))
      end
    end
  end

  it "rejects the next major line" do
    expect(requirement).not_to be_satisfied_by(Gem::Version.new("2.0.0.0"))
  end
end
