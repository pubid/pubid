# frozen_string_literal: true

module Pubid
  module AsdStan
    # The pubid-scheme URN of ASD-STAN (pubid#935).
    #
    #   ASD-STAN prEN 4650 P3 →
    #   urn:pubid:asdstan:pren:4650:pedition-3
    #   ASD-STAN prEN 3014 P4-Corrigendum 1 →
    #   urn:pubid:asdstan:pren:3014:pedition-4:cor-Corrigendum:cornum-1
    #   S1000D Issue 6.0 →
    #   urn:pubid:asdstan:ips:1000:letter-D:issue-6.0
    #
    # The number is the core of every type. The identity atoms are the
    # provisional edition, the corrigendum, the S-Series discipline letter,
    # the issue and the SMS supplement; every printed separator, marker and
    # prefix is a facet (spelling only).
    PubidUrnSchema = Pubid::RactorSupport.shareable_value(Pubid::PubidUrn.define("asdstan") do
      atom "year", "year"
      atom "provisional_edition", "pedition"
      atom "corrigendum", "cor"
      atom "corrigendum_number", "cornum"
      atom "spec_letter", "letter"
      atom "issue", "issue"
      atom "supplement", "supp"
      atom "publisher.body", "pub"

      facet "date_separator", "datesep"
      facet "corrigendum_separator", "corsep"
      facet "issue_marker", "issuemarker"
      facet "issue_separator", "issuesep"
      facet "publisher_prefix", "pubprefix"
      facet "code_separator", "codesep"

      type "pubid:asdstan:proposed-european-standard", "pren"
      type "pubid:asdstan:european-standard", "en"
      type "pubid:asdstan:technical-report", "tr"
      type "pubid:asdstan:ips-specification", "ips"
      type "pubid:asdstan:simplified-technical-english", "ste"
      type "pubid:asdstan:safety-management-standard", "sms"
      type "pubid:asdstan:identifier", "id"
    end)
  end
end
