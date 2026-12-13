# frozen_string_literal: true

module Liquid
  class PartialCache
    def self.load(template_name, context:, parse_context:)
      cached_partials = (context.registers[:cached_partials] ||= {})
      cache_key = "#{template_name}:#{parse_context.error_mode}"
      cached = cached_partials[cache_key]
      return cached if cached

      default_environment = Liquid::Environment.default
      file_system = (context.registers[:file_system] ||= default_environment.file_system)

      # make read_template_file call backwards-compatible.
      begin
        source = file_system.read_template_file(template_name)
      rescue FileSystemError
        # Attempt to load from global directory
        source = default_environment.file_system.read_template_file(template_name)
      end

      parse_context.partial = true

      template_factory = (context.registers[:template_factory] ||= Liquid::TemplateFactory.new)
      template = template_factory.for(template_name)

      begin
        partial = template.parse(source, parse_context)
      rescue Liquid::Error => e
        e.template_name = template&.name || template_name
        raise e
      end

      partial.name ||= template_name

      cached_partials[cache_key] = partial
    ensure
      parse_context.partial = false
    end
  end
end
