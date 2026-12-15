# Shared by tiktok-sizes/run and youtube-sizes/run. Source it after setting these:
#   HERE     the source's script directory, holding steps.js and measure.js
#   REELS    BumAReel/Reels
#   OUT      the output directory
#   CSS JS FEEDPATH UA   the source's page files, feed path and user agent
#   BASE     prepended to each cell's url part
#   CELLS    associative array, cell name -> "url|steps"
# Then call: run_cells "$@"
SIZES_DIR=${${(%):-%x}:A:h}
HARNESS=${SIZES_DIR:h:h:h:h}/build/verify/harness

ua() { sed -n "/static let $1 =/,/^$/p" $REELS/ReelSource.swift | grep -o '"[^"]*"' | tr -d '"\n'; }

run_cells() {
    local src=$SIZES_DIR/harness.swift
    if [[ ! -x $HARNESS || $src -nt $HARNESS ]]; then
        mkdir -p ${HARNESS:h} && swiftc -O $src -o $HARNESS || return 1
    fi
    mkdir -p $OUT && : > $OUT/matrix.txt
    typeset -A SIZE=(S 288x512 M 360x640 L 432x768)
    local cells=(${@:-${(ok)CELLS}}) cell chain s url lines fails=0
    local -a sizes
    for cell in $cells; do
        [[ -n ${CELLS[$cell]:-} ]] || { echo "unknown cell $cell; known: ${(ok)CELLS}"; return 2; }
        { cat $HERE/steps.js; echo "${CELLS[$cell]#*|}"; } > $OUT/$cell.steps.js
        url=$BASE${CELLS[$cell]%%|*}
        # Fresh at each size, then one load that walks every resize order: S>M, M>L, L>S, S>L, L>M, M>S.
        for chain in "S" "M" "L" "S M L S L M S"; do
            sizes=(); for s in ${=chain}; do sizes+=(${SIZE[$s]}); done
            lines=$($HARNESS --feed-js $REELS/feed.js --feed-path $FEEDPATH --css $CSS --js $JS --ua $UA \
                $url $OUT/$cell.steps.js $HERE/measure.js $OUT/$cell $sizes | sed "s/^/$cell /")
            print -r -- "$lines" | tee -a $OUT/matrix.txt | cut -c1-220
            [[ $lines == *pass* && $lines != *FAIL* && $lines != *error* ]] || ((fails++))
        done
    done
    echo "$fails runs with a failing cell; shots in $OUT"
}
