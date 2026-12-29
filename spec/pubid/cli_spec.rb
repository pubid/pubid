# frozen_string_literal: true

require "spec_helper"
require "json"
require "stringio"

# The command-line front end (`exe/pubid`, issue #979): parse, urn, detect,
# flavors and batch over the same engine the library exposes. These examples
# drive `Pubid::Cli.run` in-process with StringIO streams, so they assert
# exactly what the executable prints and returns.
RSpec.describe Pubid::Cli do
  def run_cli(argv, input: "")
    out = StringIO.new
    err = StringIO.new
    code = described_class.run(argv, out: out, err: err, 
                                     input: StringIO.new(input))
    [code, out.string, err.string]
  end

  describe "parse" do
    it "prints the flavor, the human form, the URN and the hash" do
      code, out, err = run_cli(["parse", "ISO 9001:2015"])

      expect(code).to eq(0)
      expect(err).to be_empty
      expect(out).to include("flavor: iso")
      expect(out).to include("human:  ISO 9001:2015")
      expect(out).to include("urn:    urn:iso:std:iso:9001")
      hash_line = 'hash:   {"_type":"pubid:iso:international-standard"'
      expect(out).to include(hash_line)
    end

    it "emits the JSON report with --json" do
      code, out, = run_cli(["parse", "ISO 9001:2015", "--json"])
      report = JSON.parse(out)

      expect(code).to eq(0)
      expect(report.keys).to eq(%w[input flavor type hash human urn urn_scheme])
      expect(report["input"]).to eq("ISO 9001:2015")
      expect(report["flavor"]).to eq("iso")
      expect(report["type"]).to eq("pubid:iso:international-standard")
      expect(report["human"]).to eq("ISO 9001:2015")
      expect(report["urn"]).to eq("urn:iso:std:iso:9001")
      expect(report["urn_scheme"]).to eq("urn")
      expect(report["hash"]).to eq(Pubid.parse("ISO 9001:2015").to_hash)
    end

    it "accepts an explicit --flavor (before or after the identifier)" do
      code_after, out_after, = run_cli(["parse", "ISO 9001:2015", "--flavor", 
                                        "iso"])
      code_before, out_before, = run_cli(["parse", "--flavor", "iso", 
                                          "ISO 9001:2015"])

      expect(code_after).to eq(0)
      expect(code_before).to eq(0)
      expect(out_after).to eq(out_before)
      expect(out_after).to include("flavor: iso")
    end

    it "maps the testsuite's tgpp flavor name to 3gpp" do
      code, out, = run_cli(["parse", "TR 21.905", "--flavor", "tgpp"])
      report = JSON.parse(run_cli(["parse", "TR 21.905", "--flavor", "tgpp", 
                                   "--json"])[1])

      expect(code).to eq(0)
      expect(out).to include("3gpp")
      expect(report["flavor"]).to eq("3gpp")
    end

    it "exits 2 on an unknown flavor" do
      code, out, err = run_cli(["parse", "ISO 9001:2015", "--flavor", 
                                "no_such_flavor"])

      expect(code).to eq(2)
      expect(out).to be_empty
      expect(err).to include('unknown flavor "no_such_flavor"')
    end

    it "exits 1 when no flavor parses the input" do
      code, out, err = run_cli(["parse", "@@@ not an identifier @@@"])

      expect(code).to eq(1)
      expect(out).to be_empty
      expect(err).not_to be_empty
    end

    it "exits 2 when the identifier argument is missing" do
      code, _, err = run_cli(["parse"])

      expect(code).to eq(2)
      expect(err).to include("an identifier argument is required")
    end

    it "joins a multi-word identifier passed as separate words" do
      code, out, = run_cli(["parse", "ASME", "B16.5-2020", "--flavor", "asme"])

      expect(code).to eq(0)
      expect(out).to include("human:  ASME B16.5-2020")
    end
  end

  describe "urn" do
    it "prints the URN on success" do
      code, out, err = run_cli(["urn", "ISO 9001:2015"])

      expect(code).to eq(0)
      expect(out.strip).to eq("urn:iso:std:iso:9001")
      expect(err).to be_empty
    end

    it "emits the JSON shape with --json" do
      code, out, = run_cli(["urn", "ISO 9001:2015", "--json"])
      report = JSON.parse(out)

      expect(code).to eq(0)
      expect(report).to eq(
        "input" => "ISO 9001:2015",
        "flavor" => "iso",
        "type" => "pubid:iso:international-standard",
        "urn" => "urn:iso:std:iso:9001",
        "urn_scheme" => "urn",
      )
    end

    it "reports the mrn scheme for an MRN identifier" do
      code, out, = run_cli(["urn", "IHO S-158:102 1.0.0", "--json"])
      report = JSON.parse(out)

      expect(code).to eq(0)
      expect(report["urn"]).to start_with("urn:mrn:")
      expect(report["urn_scheme"]).to eq("mrn")
    end

    it "exits 1 on an unparseable identifier" do
      code, out, err = run_cli(["urn", "@@@ not an identifier @@@"])

      expect(code).to eq(1)
      expect(out).to be_empty
      expect(err).not_to be_empty
    end
  end

  describe "detect" do
    it "lists the flavors that accept the identifier" do
      code, out, = run_cli(["detect", "ISO 9001:2015"])
      hits = out.lines.map(&:strip)

      expect(code).to eq(0)
      expect(hits).to include("iso")
      expect(hits).to eq(hits.sort)
    end

    it "emits a JSON array with --json" do
      code, out, = run_cli(["detect", "ISO 9001:2015", "--json"])
      hits = JSON.parse(out)

      expect(code).to eq(0)
      expect(hits).to be_an(Array)
      expect(hits).to include("iso")
    end
  end

  describe "flavors" do
    it "lists the registered flavors" do
      code, out, = run_cli(["flavors"])
      names = out.lines.map(&:strip)

      expect(code).to eq(0)
      expect(names).to include("iso", "iec", "nist")
    end
  end

  describe "batch" do
    it "reads JSONL rows and writes one JSON line per row" do
      rows_in = [
        { "id" => "a", "input" => "ISO 9001:2015", "flavor" => "iso" },
        { "id" => "b", "input" => "@@@", "flavor" => "iso" },
        { "id" => "c", "input" => "BS 5950-1:2000", "flavor" => "bsi" },
      ]
      input = "#{rows_in.map { |row| JSON.generate(row) }.join("\n")}\n"

      code, out, = run_cli(["batch"], input: input)
      rows = out.lines.map { |line| JSON.parse(line) }

      expect(code).to eq(0)
      expect(rows.map { |r| r["id"] }).to eq(%w[a b c])
      expect(rows.map { |r| r["ok"] }).to eq([true, false, true])
      expect(rows[0]["report"]["human"]).to eq("ISO 9001:2015")
      expect(rows[2]["report"]["flavor"]).to eq("bsi")
    end

    it "skips blank and non-JSON lines" do
      row = { "id" => "a", "input" => "ISO 9001:2015", "flavor" => "iso" }
      input = "\nnot json\n#{JSON.generate(row)}\n"
      code, out, = run_cli(["batch"], input: input)

      expect(code).to eq(0)
      expect(out.lines.length).to eq(1)
    end

    it "auto-detects when the row carries no flavor" do
      input = "#{JSON.generate('id' => 'a', 'input' => 'ISO 9001:2015')}\n"
      code, out, = run_cli(["batch"], input: input)
      row = JSON.parse(out)

      expect(code).to eq(0)
      expect(row["ok"]).to be(true)
      expect(row["report"]["flavor"]).to eq("iso")
    end
  end

  describe "top-level options" do
    it "prints the version" do
      code, out, = run_cli(["--version"])

      expect(code).to eq(0)
      expect(out.strip).to eq("pubid #{described_class.version}")
      expect(described_class.version).to match(/\A\d+\.\d+\.\d+/)
    end

    it "reads the version from the activated gem spec" do
      spec_version = Gem.loaded_specs.fetch("pubid").version.to_s

      expect(described_class.version).to eq(spec_version)
    end

    it "prints the usage with --help" do
      code, out, = run_cli(["--help"])

      expect(code).to eq(0)
      expect(out).to include("Usage: pubid <command>")
    end

    it "exits 2 on an unknown command" do
      code, _, err = run_cli(["bogus"])

      expect(code).to eq(2)
      expect(err).to include('unknown command "bogus"')
    end

    it "exits 2 with the usage when no command is given" do
      code, _, err = run_cli([])

      expect(code).to eq(2)
      expect(err).to include("Usage: pubid <command>")
    end
  end

  describe "exe/pubid" do
    it "is an executable that hands ARGV to Pubid::Cli.run" do
      path = File.expand_path("../../exe/pubid", __dir__)
      source = File.read(path)

      # Git on Windows does not carry the POSIX executable bit.
      expect(File.executable?(path)).to be(true) unless Gem.win_platform?
      expect(source).to start_with("#!/usr/bin/env ruby\n")
      expect(source).to include("Pubid::Cli.run(ARGV)")
    end
  end
end
