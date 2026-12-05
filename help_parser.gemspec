Gem::Specification.new do |s|
  ## INFO ##
  s.name     = 'help_parser'
  s.version  = '10.0.261205'
  s.homepage = 'https://github.com/carlosjhr64/help_parser'
  s.author   = 'CarlosJHR64'
  s.email    = 'carlosjhr64@gmail.com'
  s.date     = '2026-12-05'
  s.licenses = ['MIT']
  ## DESCRIPTION ##
  s.summary  = <<~SUMMARY
    Options parsing based on your help text.
  SUMMARY
  s.description = <<~DESCRIPTION
    Options parsing based on your help text.
  DESCRIPTION
  ## FILES ##
  s.require_paths = ['lib']
  s.files = %w[
    .version
    CREDITS.md
    README.md
    bin/help_parser
    dependencies.txt
    lib/help_parser.rb
    lib/help_parser/aliases.rb
    lib/help_parser/completion.rb
    lib/help_parser/constants.rb
    lib/help_parser/exceptions.rb
    lib/help_parser/macros.rb
    lib/help_parser/options.rb
    lib/help_parser/parse_argv.rb
    lib/help_parser/parse_help.rb
    lib/help_parser/type_map.rb
    lib/help_parser/validate.rb
    man/help_parser.1
    man/help_parser.md
    pkg/README.md
  ]
  s.executables << 'help_parser'
  ## REQUIREMENTS ##
  s.required_ruby_version = '~> 4.0', '>= 4.0.0'
end
