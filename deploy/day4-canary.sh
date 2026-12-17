#!/bin/bash

for i in {1..20}; do curl "http://$(minikube ip)/api/version"; echo; done
