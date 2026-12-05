@myprog
Feature: Testing examples/myprog

  Background:
    * Given command "ruby examples/myprog"

  Scenario: -h --help
    * Given option "-h --help"
    * When we run command
    * Then exit status is "0"
    * Then stderr is ""

  Scenario: b
    * Given option "b"
    * When we run command
    * Then exit status is "0"
    * Then stderr is ""
    * Then stdout is '{0 => "myprog", 1 => "b", "b" => "b"}'

  Scenario: a literal b
    * Given option "a literal b"
    * When we run command
    * Then exit status is "0"
    * Then stderr is ""
    * Then stdout is '{0 => "myprog", 1 => "a", 2 => "literal", 3 => "b", "a" => "a", "b" => "b"}'
