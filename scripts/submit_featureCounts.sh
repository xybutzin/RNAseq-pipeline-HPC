source config.sh

sbatch -p $PARTITION -t 3:00:00 -c $THREADS --mem $MEM \
    --job-name=fCounts \
    --output=${OUTDIR}/logs/fCounts_%j.out \
    --error=${OUTDIR}/logs/fCounts_%j.err \
    --wrap="bash run_featureCounts.sh"
