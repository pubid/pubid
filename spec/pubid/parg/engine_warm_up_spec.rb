# frozen_string_literal: true

RSpec.describe "PARG engine warm-up (parsanol-rs#1157)" do
  let(:warm_up_bytes) { 64 * 1024 }

  def parse_after_warm_up(flavor, reference)
    (warm_up_bytes / reference.bytesize).times { flavor.parse(reference) }
    flavor.parse(reference)
  end

  it "keeps the IALA subpart" do
    identifier = parse_after_warm_up(Pubid::Iala, "IALA A12-01")

    expect(identifier.to_hash).to include("number" => "12-01")
  end

  it "keeps the ANSI copublisher" do
    identifier = parse_after_warm_up(Pubid::Ansi, "ANSI/UL 94-2023")

    expect(identifier.to_hash)
      .to include("copublishers" => [{ "body" => "UL" }])
  end
end
