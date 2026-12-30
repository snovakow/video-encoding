#!/bin/bash

# General floating point arithmetic. Does not work on windows git terminal.
# If not sourced, need to escape '"x"' to use brackets '(' ')'
function calc {
    echo $1 | bc -l
}

# Floating point operations

function add {
    echo $1 $2 | awk '{ print $1 + $2 }'
}
function sub {
    echo $1 $2 | awk '{ print $1 - $2 }'
}
function mul {
    echo $1 $2 | awk '{ print $1 * $2 }'
}
function div {
    echo $1 $2 | awk '{ print $1 / $2 }'
}
function sqrt {
    echo $1 | awk '{ print sqrt($1) }'
}
function log {
    echo $1 | awk '{ print log($1) / log(2) }'
}
function round {
    echo $1 | awk 'function round(val){return (val < int(val)+0.5) ? int(val) : int(val)+1}{printf "%d", round($1)}'
}
function ceil {
    echo $1 | awk 'function ceil(val){return (val == int(val)) ? val : int(val)+1}{printf "%d", ceil($1)}'
}
function floor {
    echo $1 | awk '{printf "%d", $1}'
}
function max {
    echo $1 $2 | awk 'function max(val1, val2){return (val1 >= val2) ? val1 : val2}{print max($1, $2)}'
}
function min {
    echo $1 $2 | awk 'function min(val1, val2){return (val1 <= val2) ? val1 : val2}{print min($1, $2)}'
}

# Integer operations
function div_round {
    echo $((($1+$2/2)/($2)))
}
function div_floor {
    echo $((($1)/($2)))
}
function div_ceil {
    echo $((($1+$2-1)/($2)))
}

# Following functions can only be sourced as they return values in arguments

function lib_div_parse { # result, input_num/den, opt_result_num, opt_result_den
    local __split=(${2/\// })
    local __num=${__split[0]}
    local __den=${__split[1]}
    if [[ -z $__den ]]; then __den=1; fi
    if [ $# -ge 3 ]; then
        local __num_=$3
        eval $__num_="'$__num'"
    fi
    if [ $# -ge 4 ]; then
        local __den_=$4
        eval $__den_="'$__den'"
    fi
    local __result_=$1
    local __result=$(div $__num $__den)
    eval $__result_="'$__result'"
}

# Execute function call only if not sourced
if [[ $0 = "$BASH_SOURCE" ]]; then
    eval $*
fi
