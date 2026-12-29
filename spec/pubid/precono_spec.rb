# frozen_string_literal: true

require "spec_helper"
require "precono"

RSpec.describe "Pubid Precono integration" do
  # A real handler recording every message handed to it (no doubles).
  let(:recorder_class) do
    Class.new do
      attr_reader :diagnostics, :events

      def initialize
        @diagnostics = []
        @events = []
      end

      def emit_diagnostic(diagnostic)
        @diagnostics << diagnostic
      end

      def emit_log_event(event)
        @events << event
      end
    end
  end

  let(:sink) { recorder_class.new }

  describe Pubid::Diagnostics do
    it "declares a valid pubid profile" do
      profile = Pubid.precono_profile
      expect(Precono.validate_profile(profile)).to be_empty
      expect(profile["source"]).to eq("pubid")
      expect(profile["channels"].map { |channel| channel["name"] })
        .to include("pubid.parse")
    end

    it "exposes a frozen, shareable profile" do
      expect(Pubid.precono_profile).to be_frozen
      if defined?(Ractor)
        expect(Ractor.shareable?(Pubid.precono_profile)).to be(true)
      end
    end

    it "exposes the declared channels through the provider API" do
      expect(Pubid.precono_channels).to eq(Pubid.precono_profile["channels"])
      expect(described_class.channels.map { |channel| channel["name"] })
        .to include("pubid.parse")
    end

    it "builds a valid diagnostic for a declared code" do
      diagnostic = described_class.diagnostic(
        code: "PUBID_VOLUME_MISMATCH",
        message: "volume mismatch",
      )
      expect(diagnostic).to be_a(Precono::Diagnostic)
      expect(diagnostic.source).to eq("pubid")
      expect(diagnostic.severity).to eq("warning")
      expect(Precono.validate("diagnostic", diagnostic.to_h)).to be_empty
      expect(
        Precono.validate_with_registry(
          "diagnostic", diagnostic.to_h, [Pubid.precono_profile]
        ),
      ).to be_empty
    end

    it "rejects an undeclared diagnostic code" do
      expect do
        described_class.diagnostic(code: "PUBID_NOPE", message: "x")
      end.to raise_error(ArgumentError, /undeclared/)
    end

    it "delivers emitted diagnostics to the configured handler" do
      described_class.with_handler(sink) do
        returned = described_class.warn(
          code: "PUBID_EXPORT_WARNING",
          message: "export warning",
          metadata: { "pubid.flavor" => "iso" },
        )
        expect(sink.diagnostics).to eq([returned])
      end
    end

    it "delivers the OIML volume mismatch warning as a diagnostic" do
      described_class.with_handler(sink) do
        Pubid::Oiml.parse("OIML Bulletin LXVI(2) 20260211")
      end
      diagnostic = sink.diagnostics.last
      expect(diagnostic).to be_a(Precono::Diagnostic)
      expect(diagnostic.code).to eq("PUBID_VOLUME_MISMATCH")
      expect(diagnostic.metadata).to eq({ "pubid.flavor" => "oiml" })
      expect(
        Precono.validate_with_registry(
          "diagnostic", diagnostic.to_h, [Pubid.precono_profile]
        ),
      ).to be_empty
    end

    it "keeps stderr warning output through the default handler" do
      expect do
        Pubid::Oiml.parse("OIML Bulletin LXVI(2) 20260211")
      end.to output(/OIML Bulletin citation volume mismatch/).to_stderr
    end
  end

  describe "channel logging" do
    it "emits a LogEvent on the declared pubid.parse channel during parse" do
      Pubid::Diagnostics.with_channel_handler(sink) do
        Pubid.parse("ISO 12345:2020")
      end
      expect(sink.events).not_to be_empty
      event = sink.events.first
      expect(event).to be_a(Precono::LogEvent)
      expect(event.channel).to eq("pubid.parse")
      expect(event.attributes["format"]).to eq("human")
      expect(event.attributes["input_length"]).to eq("ISO 12345:2020".length)
      expect(Precono.validate("log_event", event.to_h)).to be_empty
    end

    it "discards telemetry with the default NullHandler" do
      expect(
        Pubid::Diagnostics.log("pubid.parse", level: "info", message: "x"),
      ).to be_nil
    end

    it "rejects undeclared channels" do
      expect do
        Pubid::Diagnostics.log("pubid.nope", level: "info")
      end.to raise_error(ArgumentError, /undeclared channel/)
    end

    it "filters events below the channel's declared level" do
      Pubid::Diagnostics.with_channel_handler(sink) do
        expect(
          Pubid::Diagnostics.log("pubid.parse", level: "debug"),
        ).to be_nil
      end
      expect(sink.events).to be_empty
    end
  end
end
