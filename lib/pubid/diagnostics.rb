# frozen_string_literal: true

require "json"
require "precono"
require_relative "diagnostics/null_handler"
require_relative "diagnostics/stderr_handler"
require_relative "diagnostics/channel_logger"

module Pubid
  # Precono integration for Pubid: the pubid profile fragment, its declared
  # channels, diagnostic emission and per-Ractor channel logging.
  #
  # Libraries never print directly. A warning becomes a Precono::Diagnostic
  # delivered to the current handler; the default StderrHandler writes the
  # message to $stderr, preserving the historical warning output. Telemetry
  # goes through a declared channel (e.g. "pubid.parse") to the current
  # Ractor's ChannelLogger, whose default NullHandler discards events. A host
  # replaces either handler through the provider API (handler= /
  # channel_handler=, or the scoped with_handler / with_channel_handler).
  module Diagnostics
    SOURCE = "pubid"

    PROFILE = Precono::DeepFreeze.call(
      JSON.parse(
        File.read(File.expand_path("diagnostics/profile.json", __dir__)),
      ),
    )

    class << self
      # ---- Provider API --------------------------------------------------

      # The frozen profile fragment from precono-schema (profiles/pubid.json).
      def profile
        PROFILE
      end

      # The channels declared by the profile.
      def channels
        PROFILE["channels"]
      end

      # ---- Diagnostic sink (host configurable, per Ractor) ----------------

      # The current Ractor's diagnostic handler. Defaults to StderrHandler,
      # which keeps the historical warning output on $stderr.
      def handler
        state[:handler] || StderrHandler.instance
      end

      # Install the current Ractor's diagnostic handler.
      def handler=(sink)
        state[:handler] = sink
        sink
      end

      # Run the block with +sink+ as the current Ractor's diagnostic handler.
      def with_handler(sink)
        previous = handler
        self.handler = sink
        yield sink
      ensure
        self.handler = previous
      end

      # ---- Channel logger (per Ractor, NullHandler default) --------------

      # The current Ractor's channel event handler. Defaults to NullHandler.
      def channel_handler
        state[:channel_handler] || NullHandler.instance
      end

      # Install the current Ractor's channel event handler.
      def channel_handler=(sink)
        state[:channel_handler] = sink
        state[:channel_logger] = nil
        sink
      end

      # Run the block with +sink+ as the current Ractor's channel handler.
      def with_channel_handler(sink)
        previous = channel_handler
        self.channel_handler = sink
        yield sink
      ensure
        self.channel_handler = previous
      end

      # The current Ractor's channel logger, materialised from the frozen
      # profile and the Ractor's channel handler.
      def channel_logger
        cached = state[:channel_logger]
        return cached if cached

        logger = ChannelLogger.new(profile: PROFILE, handler: channel_handler)
        state[:channel_logger] = logger
        logger
      end

      # ---- Emit ----------------------------------------------------------

      # Build a validated Precono::Diagnostic for a code declared by the
      # pubid profile.
      def diagnostic(code:, message:, **options)
        entry = code_entry(code)
        Precono::Diagnostic.new(
          code: code,
          severity: options.delete(:severity) ||
            entry["default_severity"] || "warning",
          message: message,
          source: SOURCE,
          **options,
        )
      end

      # Build a diagnostic and deliver it to the current handler. Returns
      # the diagnostic value.
      def emit(code:, message:, **options)
        record = diagnostic(code: code, message: message, **options)
        handler.emit_diagnostic(record)
        record
      end

      # Emit a warning diagnostic (severity "warning").
      def warn(code:, message:, **options)
        emit(code: code, message: message, severity: "warning", **options)
      end

      # Emit a telemetry event on a declared channel through the current
      # Ractor's channel logger. Returns the Precono::LogEvent, or nil when
      # the event is filtered or the handler is NullHandler.
      def log(channel, level: "info", message: nil, attributes: nil,
              correlation_id: nil)
        channel_logger.log(
          channel,
          level: level,
          message: message,
          attributes: attributes,
          correlation_id: correlation_id,
        )
      end

      private

      def code_entry(code)
        entry = PROFILE["codes"][code]
        unless entry
          raise ArgumentError,
                "undeclared pubid diagnostic code: #{code.inspect}"
        end

        entry
      end

      # The per-Ractor state bag (main Ractor: module ivar; worker Ractor:
      # that Ractor's local storage), through Pubid's Ractor isolation layer.
      def state
        RactorSupport.store(Diagnostics)
      end
    end
  end
end
