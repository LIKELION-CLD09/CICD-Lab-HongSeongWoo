set $service_url http://app-blue:8080;

Set-Content -Path .\deploy\nginx\service-env.inc -Value "set `$service_url http://app-blue:8080;" -Encoding ascii
Get-Content .\deploy\nginx\service-env.inc
