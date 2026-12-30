module Pubid
  module BsiPfs
    # Human renderer, generated from the canonical template.
    class Renderer < ::Pubid::Renderers::Base
      # The designation faces (the typed trio and the face-only
      # designations): the token that selected the class prints
      # where the face names the publisher — the column keeps
      # the organization default. A face-only type carries no
      # serialized type, so the face reads the class's own short.
DESIGNATION_FACES = Pubid::RactorSupport.shareable_value(["PAS", "PD", "DD", "TS", "AMD", "BSI Flex"].freeze)

      FACE_index_format = Pubid::RactorSupport.shareable_value({
        "colon" => ":",
        "space" => " ",
      }.freeze)
      def render(**_opts)
        f = render_fields(@id)
        "#{if f[:publisher] && f[:number] && f[:edition]; "#{f[:publisher]} #{f[:number]} v#{f[:edition]}#{(":#{f[:year]}#{("-#{f[:month]}") if f[:month]}") if f[:year]}" elsif f[:publisher] && f[:number] && f[:separator] && f[:addendum_number] && f[:addendum_year]; "#{f[:publisher]} #{f[:number]}#{("-#{f[:part]}") if f[:part]}#{(":#{f[:year]}") if f[:year]}#{f[:separator]}Addendum#{(" #{f[:addendum_type]}") if f[:addendum_type]} #{f[:addendum_number]}:#{f[:addendum_year]}" elsif f[:publisher] && f[:number] && f[:index_format] && f[:year]; "#{f[:publisher]} #{f[:number]}#{f[:index_format]}Index#{(" Issue #{f[:issue_number]}") if f[:issue_number]}:#{f[:year]}" elsif f[:publisher] && f[:number] && f[:test_series] && f[:test_id] && f[:year]; "#{f[:publisher]} #{f[:number]}:#{f[:test_series]}:#{f[:test_id]}:#{f[:year]}" elsif f[:publisher] && f[:adopted]; "#{f[:publisher]} #{f[:adopted]}" elsif f[:publisher] && f[:number]; "#{f[:publisher]} #{f[:number]}#{("-#{f[:part]}") if f[:part]}#{("/#{f[:supplement_code]}") if f[:supplement_code]}#{("#{f[:print_code_sep]}#{f[:print_code]}") if f[:print_code_sep] && f[:print_code]}#{(":#{f[:year]}") if f[:year]}"; end}#{("#{f[:supplements]}") if f[:supplements]}#{(" (R#{f[:reaffirmation_year]})") if f[:reaffirmation_year]}"
      end

      private

      # The adoption face: the adopted document, with the
      # wrapper's own edition face after it (the declared glued
      # ED form — the hook lifts the ordinal onto the wrapper).
      def view_adopted(root)
        adopted = root.respond_to?(:base) ? root.base : nil
        return nil unless adopted

        edition = root.edition
        edition ? "#{adopted} ED#{edition}" : adopted.to_s
      end

      # The field view: a wrapper reads through to the wrapped
      # standard and composes the printed run once — the standalone
      # chain behind its slash, the consolidated members behind the
      # plus — and the fragment face follows its base.
      def render_fields(id)
        root = id
        run = +""
        members = nil
        frag = nil
        if root.is_a?(Identifiers::ConsolidatedIdentifier)
          base, *consolidated = root.identifiers
          members = consolidated
          root = base
        end
        while root.is_a?(Identifiers::Supplement)
          run.prepend("/#{root.supplement_notation}")
          root = root.base
        end
        members&.each do |member|
          if member.is_a?(Identifiers::Amendment) && member.amd_suffix_form
            run << " AMD#{member.number.to_s.match?(/\A\d+\z/) ? '' : ' '}#{member.number}"
          else
            run << "+#{member.supplement_notation}"
          end
        end
        wrapped = nil
        if root.is_a?(Identifiers::AddendumDocument) && root.base
          wrapped = root
          root = root.base
        end
        view = {
          publisher: (t = root.type&.abbr || root.class.type[:short]) && DESIGNATION_FACES.include?(t) ? t : (root.publisher&.respond_to?(:body) ? root.publisher.body : root.publisher),
          number: root.number,
          part: root.part,
          year: root.date&.year,
          edition: root.edition,
          month: root.month.nil? ? nil : format("%02d", root.month),
          supplement_code: root.supplement_code,
          print_code_sep: root.print_code_sep,
          print_code: root.print_code,
          reaffirmation_year: root.reaffirmation_year,
          separator: wrapped ? wrapped.separator : nil,
          addendum_type: wrapped ? wrapped.addendum_type : nil,
          addendum_number: wrapped ? wrapped.addendum_number : nil,
          addendum_year: wrapped ? wrapped.addendum_year : nil,
          index_format: FACE_index_format.fetch(root.index_format, root.index_format),
          issue_number: root.issue_number,
          test_series: root.test_series,
          test_id: root.test_id,
          adopted: view_adopted(root),
        }
        view[:supplements] = run.empty? ? nil : run
        view
      end
    end
  end
end
