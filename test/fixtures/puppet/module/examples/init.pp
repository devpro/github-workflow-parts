# writes to the temporary folder of each operating system, so that the example runs on Linux and on Windows
$fixture_path = $facts['os']['family'] ? {
  'windows' => 'C:/Windows/Temp/puppet-fixture.txt',
  default   => '/tmp/puppet-fixture.txt',
}

class { 'fixture':
  path => $fixture_path,
}
