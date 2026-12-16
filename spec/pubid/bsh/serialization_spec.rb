# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Pubid::Bsh identifier hash round-trip" do
  %w[BSH\ 20061 BSH\ 5000 BSH\ 00000].each do |ref|
    describe ref do
      let(:identifier) { Pubid::Bsh::Identifier.parse(ref) }
      let(:hash) { identifier.to_hash }

      it "serializes to a non-empty hash" do
        expect(hash).not_to be_empty
      end

      it "carries the pubid:bsh:publication _type tag" do
        expect(hash["_type"]).to eq("pubid:bsh:publication")
      end

      it "preserves the number" do
        expect(hash["number"]).to eq(ref.split.last)
      end

      it "rebuilds an equal identifier from its hash" do
        rebuilt = Pubid::Bsh::Identifier.from_hash(hash)
        expect(rebuilt.to_s).to eq(identifier.to_s)
      end

      it "round-trips idempotently through to_hash" do
        rebuilt = Pubid::Bsh::Identifier.from_hash(hash)
        expect(rebuilt.to_hash).to eq(hash)
      end
    end
  end
end
