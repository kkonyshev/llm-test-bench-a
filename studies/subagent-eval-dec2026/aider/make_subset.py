#!/usr/bin/env python3
"""Build a fixed, reproducible subset of the Aider Polyglot exercises: N per language, chosen with a fixed seed.
Usage: make_subset.py SRC_DIR DST_DIR [N=15] [SEED=20261202]
Copies <lang>/exercises/practice/<exercise> for the chosen exercises and writes DST_DIR/SUBSET.txt with the list,
so every model runs exactly the same tasks (the full set takes ~17 h per model with thinking on)."""
import os, random, shutil, sys

src, dst = sys.argv[1], sys.argv[2]
n = int(sys.argv[3]) if len(sys.argv) > 3 else 15
seed = int(sys.argv[4]) if len(sys.argv) > 4 else 20261202
rng = random.Random(seed)
chosen = []
for lang in sorted(os.listdir(src)):
    practice = os.path.join(src, lang, "exercises", "practice")
    if not os.path.isdir(practice):
        continue
    names = sorted(os.listdir(practice))
    for name in sorted(rng.sample(names, min(n, len(names)))):
        shutil.copytree(os.path.join(practice, name), os.path.join(dst, lang, "exercises", "practice", name))
        chosen.append("%s/%s" % (lang, name))
with open(os.path.join(dst, "SUBSET.txt"), "w") as f:
    f.write("# %d per language, seed %d, from %s\n" % (n, seed, os.path.basename(os.path.normpath(src))))
    f.write("\n".join(chosen) + "\n")
print("%d exercises -> %s" % (len(chosen), dst))
