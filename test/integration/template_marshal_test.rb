# frozen_string_literal: true

require 'test_helper'

# Parsed templates are cached in a marshalling cache in host applications
# (Rails.cache with a file/memcached store, for instance). These tests pin the
# property that a parsed Template survives a Marshal round-trip and still
# renders, and that the non-marshalable environment is restored on load.
class TemplateMarshalTest < Minitest::Test
  include Liquid

  def test_parsed_template_round_trips_through_marshal
    source = <<~LIQUID
      {% for i in (1..3) %}{{ i }}:{{ forloop.odd }} {% endfor %}
      {{ name | upcase }} {{ 2 | plus: 3 }}
    LIQUID
    template = Template.parse(source)
    expected = template.render('name' => 'bob')

    restored = Marshal.load(Marshal.dump(template))

    assert_equal(expected, restored.render('name' => 'bob'))
  end

  def test_marshaled_template_restores_the_default_environment
    template = Marshal.load(Marshal.dump(Template.parse('{{ 1 | plus: 1 }}')))

    assert_same(Environment.default, template.instance_variable_get(:@environment))
  end

  def test_marshaled_template_keeps_nested_partial_parse_context_renderable
    template = Marshal.load(Marshal.dump(Template.parse('{% assign x = 1 %}{{ x | plus: 1 }}')))

    assert_equal('2', template.render)
  end

  # Partials are parsed with a ParseContext (not a Hash) as their options, which
  # used to break Template#marshal_dump. Also verify the template name survives
  # so include/render error messages keep their context.
  def test_marshals_a_partial_parsed_with_a_parse_context
    parse_context = ParseContext.new
    parse_context.partial = true
    template = Template.parse('{{ name | upcase }}', parse_context)
    template.name = 'snippet'

    restored = Marshal.load(Marshal.dump(template))

    assert_equal('BOB', restored.render('name' => 'bob'))
    assert_equal('snippet', restored.name)
  end
end
