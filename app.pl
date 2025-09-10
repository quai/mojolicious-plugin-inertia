#!/usr/bin/env perl

use strict;
use warnings;

use FindBin qw($RealBin);
use lib "$RealBin/lib";

# Start command line interface for application
require Mojolicious::Commands;
Mojolicious::Commands->start_app('InertiaTest');