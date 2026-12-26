# frozen_string_literal: true

require "spec_helper"

# Populate the registry at collection time so the per-flavor examples below are
# generated for every registered flavor (flavor_names is empty until loaded).
Pubid.eager_load_flavors!

# Cross-flavor guard for the "every parser accepts a partial reference"
# invariant. relaton looks a document up by a bare reference (one that omits the
# trailing publication date / version / year) and matches a whole catalogue
# collection via `matches?(row, ignore: [...])`. That only works if the partial
# ref *parses*, leaving the omitted component nil. This spec locks the invariant
# so a newly-added flavor cannot silently regress it — mirroring the
# registry-driven `spec/pubid/prefixes_spec.rb` and
# `spec/pubid/parse_interface_spec.rb`.
#
# `matches?` semantics are covered per-flavor (e.g.
# spec/pubid/etsi/partial_spec.rb); here we only assert parse + nil-omitted.
RSpec.describe "partial reference parsing (cross-flavor)" do
  # One bare/partial reference per registered flavor, plus the attribute(s) it
  # omits (asserted nil). Keyed by the registry's lowercased string flavor name
  # (so "3gpp", "cen" and "cen_cenelec" all appear). Flavors whose natural
  # reference carries no separable date/version omit nothing (`omits: []`): the
  # example is then just a "the bare form still parses" regression guard.
  PARTIAL_REFS = {
    "iso" => { ref: "ISO 9001", omits: [:year] },
    "iec" => { ref: "IEC 60601", omits: [:year] },
    "etsi" => { ref: "ETSI EN 300 175", omits: %i[version date] },
    "nist" => { ref: "NIST SP 800-53", omits: [:year] },
    "ieee" => { ref: "IEEE 802.3", omits: [:year] },
    "itu" => { ref: "ITU-T G.711", omits: %i[date version] },
    "gost" => { ref: "ГОСТ 34.201", omits: [:year] },
    "bsi" => { ref: "BS 5839", omits: [:year] },
    "cen_cenelec" => { ref: "EN 13485", omits: [:year] },
    "cen" => { ref: "EN 13485", omits: [:year] },
    "calconnect" => { ref: "CC 11001", omits: [:date] },
    "jcgm" => { ref: "JCGM 100", omits: [:date] },
    "bipm" => { ref: "CCTF REC 2", omits: [:year] },
    "csa" => { ref: "CSA Z299.1", omits: [:year] },
    "ashrae" => { ref: "ASHRAE 15", omits: [:year] },
    "cie" => { ref: "CIE 015", omits: [:year] },
    "idf" => { ref: "IDF 148-1", omits: [:year] },
    "oiml" => { ref: "OIML V 1", omits: [:date] },
    "jis" => { ref: "JIS A 0001", omits: [:year] },
    "ansi" => { ref: "ANSI C135.14", omits: [:year] },
    "asme" => { ref: "ASME B18.3", omits: [:year] },
    "api" => { ref: "API 1509", omits: [:year] },
    "easc" => { ref: "ПМГ 126", omits: [:year] },
    "astm" => { ref: "ASTM A6", omits: [:year] },
    # IHO's trailing component is one discriminator of edition / volume
    # [issue] (P-1 and P-6 are volume-keyed and the yearbook year IS a
    # volume; S-series carry the dotted edition, never a year), so a
    # bare reference leaves all four nil and wildcards the series. The
    # S-158 member designator (product) wildcards with them: a bare
    # "IHO S-158" is the framework, not a member.
    "iho" => { ref: "IHO S-158",
               omits: %i[edition year volume issue product] },
    "oasis" => { ref: "OASIS EDXL", omits: [:version] },
    "sae" => { ref: "SAE AIR1936", omits: [:date] },
    "adobe" => { ref: "Adobe TN 5014", omits: [] },
    "iana" => { ref: "IANA calipso", omits: [] },
    "xsf" => { ref: "XEP 0001", omits: [] },
    "bsh" => { ref: "BSH 20061", omits: [] },
    # NEMA: the edition year is the separable trailing component.
    "nema" => { ref: "NEMA MG 10070", omits: [:year] },
    # NISO: the edition year is the separable trailing component.
    "niso" => { ref: "NISO RP-30", omits: [:year] },
    "ietf" => { ref: "STD 3", omits: [] },
    "ccsds" => { ref: "CCSDS 121.0-B-1", omits: [] },
    # ECMA carries the edition and volume as separable trailing suffixes
    # (" ed3", " vol2"), so a bare reference leaves both nil and wildcards every
    # edition under `matches?(row, ignore: %i[edition volume])`.
    "ecma" => { ref: "ECMA TR/18", omits: %i[edition volume] },
    "plateau" => { ref: "PLATEAU Technical Report #00", omits: [] },
    "iala" => { ref: "S1070", omits: [] },
    # OGC: the "<yy>" year is the mandatory leading field of the "<yy>-<nnn>"
    # number, so there is no dateless partial form to construct.
    "ogc" => { ref: "24-032r1", omits: [] },
    # AMCA genuinely REQUIRES the trailing "-YY" year today, so no partial form
    # parses yet — partial-ref support for it is future laggard work. Use the
    # canonical full form as a plain "still parses" regression guard
    # (omits: []) until that lands.
    "amca" => { ref: "AMCA Publication 211-22", omits: [] },
    # 3GPP: both trailing qualifiers are separable — ":<release>" and
    # "/<version>" are each optional, so a bare document reference parses with
    # both nil.
    "3gpp" => { ref: "3GPP TS 23.207", omits: %i[release version] },
    # W3C: the publication date is an optional, separable trailing "-YYYYMMDD"
    # group; a type+code reference with no date parses with date nil.
    "w3c" => { ref: "W3C NOTE-xml-names", omits: [:date] },
    # GB: year is the trailing "-YYYY" group, separable.
    "gb" => { ref: "GB/T 20223", omits: [:year] },
    # OMG: no date, but the trailing version and document part are both
    # separable, so a bare acronym is a wildcard over every version and volume.
    "omg" => { ref: "OMG UML", omits: %i[version part] },
    # EU: a reference always states the year ("EU Regulation 1227/2011"),
    # because a bare number cannot tell a regulation of 2011 from 1227.
    "eu" => { ref: "EU Regulation 1227/2011", omits: [] },
    # UN: identifier has no separable date; the bare committee path parses.
    "un" => { ref: "TRADE/WP.4/1068", omits: [] },
    # EVS: year is the trailing ":YYYY" of the adopted EN reference and is
    # separable; without it the national adoption parses with year nil.
    "evs" => { ref: "EVS-EN 18216", omits: [:year] },
    # DOI: identifier has no separable date.
    "doi" => { ref: "doi:10.1000/182", omits: [] },
    # The PFS-compiled dev alias of doi: a whole-identity scheme,
    # no separable trailing component.
    "doi_pfs" => { ref: "doi:10.1000/182", omits: [] },
    # The PFS-compiled dev alias of etsi: version and date are the
    # separable trailing components, exactly as the coded flavor's entry
    # above (%i[version date]) — the grammar's trailing optionals.
    "etsi_pfs" => { ref: "ETSI EG 200 053", omits: %i[version date] },
    # The PFS-compiled dev alias of calconnect: the calendar binding is
    # the separable trailing component, exactly as the coded flavor's
    # entry above.
    "calconnect_pfs" => { ref: "CC 11001", omits: [:date] },
    # The PFS-compiled dev alias of cen_cenelec: the published year is
    # separable, exactly as the coded flavor's entry above.
    "cen_pfs" => { ref: "EN 13485", omits: [:year] },
    # The PFS-compiled module-composition alias of bsi: the publication
    # year is the separable trailing component, exactly as the coded
    # flavor's entry above.
    "bsi_pfs" => { ref: "BS 10005", omits: [:year] },
    # ISBN: identifier has no separable date.
    "isbn" => { ref: "ISBN 978-3-16-148410-0", omits: [] },
    # arXiv: the trailing vN version is separable; a bare id matches every
    # version under ===.
    "arxiv" => { ref: "arXiv:2301.00001", omits: [:version] },
    # WMO: the edition is the separable trailing component of both series
    # (the calendar-year "2025 edition" of the WMO-No. series, the dotted
    # x.y.z of the S-100 shapes), so a bare reference leaves it nil and
    # wildcards every edition.
    "wmo" => { ref: "WMO-No. 1364", omits: [:edition] },
    # AIA: the revision is the separable trailing component.
    "aia" => { ref: "NAS 1149", omits: [:revision] },
    # ASD-STAN: the issue of the S-Series is the separable trailing component.
    "asd_stan" => { ref: "S1000D", omits: [:issue] },
    "asd-stan" => { ref: "S1000D", omits: [:issue] },
    # AAMI: the colon year is the separable trailing component, so a bare
    # reference ("AAMI TIR30") wildcards every edition.
    "aami" => { ref: "AAMI TIR30", omits: [:year] },
    # UL: the edition year is the separable trailing component ("UL
    # 62368-1:2020"), so a bare "UL 62368-1" wildcards every edition.
    "ul" => { ref: "UL 62368-1", omits: [:year] },
  }.freeze

  it "has a partial-ref entry for every registered flavor" do
    missing = Pubid::Registry.flavor_names - PARTIAL_REFS.keys
    expect(missing).to be_empty,
                       "add a PARTIAL_REFS entry for: #{missing.join(', ')}"
  end

  it "has no stale entry for an unregistered flavor" do
    stale = PARTIAL_REFS.keys - Pubid::Registry.flavor_names
    expect(stale).to be_empty,
                     "remove stale PARTIAL_REFS entry: #{stale.join(', ')}"
  end

  PARTIAL_REFS.each do |flavor, spec|
    it "#{flavor} parses the partial reference #{spec[:ref].inspect}" do
      id = Pubid::Registry.get(flavor).parse(spec[:ref])
      expect(id).to be_a(Pubid::Identifier)
      spec[:omits].each do |attr|
        expect(id.public_send(attr)).to(
          be_nil, "expected #{flavor} ##{attr} to be nil for the partial ref " \
                  "#{spec[:ref].inspect}, got #{id.public_send(attr).inspect}"
        )
      end
    end
  end
end
