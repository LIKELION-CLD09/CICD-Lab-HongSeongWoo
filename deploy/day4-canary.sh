#!/bin/bash
address=$1

for i in {1..20}; do curl "http://$address/api/version"; echo; done
