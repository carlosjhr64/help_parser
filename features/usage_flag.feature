@usage_flag
Feature: Testing examples/usage_flag

  Background:
    * Given command "ruby examples/usage_flag"

  Scenario: -h --help
    * Given option "-h --help"
    * When we run command
    * Then exit status is "78"
    * Then stderr is "Unrecognized usage token:  --foo"
    * Then stdout is ""
