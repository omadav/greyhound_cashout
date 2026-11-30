# Assembles revision/manuscript/manuscript_revised.tex from the ORIGINAL manuscript's preamble,
# Introduction and Declarations (copied verbatim) and the revised abstract and body in parts/.
import os
root = os.path.dirname(os.path.abspath(__file__))
orig = open(os.path.join(root, "..", "manuscript", "manuscript.tex")).read()
M = os.path.join(root, "manuscript")
sep = "% =============================================================================\n"
i_abs = orig.index("\\abstract{"); i_kw = orig.index("\\keywords{")
i_gm = orig.index(sep + "\\section{General Method}"); i_dec = orig.index(sep + "\\section*{Declarations}")
pre = orig[:i_abs].replace("\\input{numbers}\n", "\\input{numbers}\n\\input{numbers_revision}\n")
out = pre + open(os.path.join(M, "parts", "abstract.tex")).read() + "\n" + orig[i_kw:i_gm] + \
      open(os.path.join(M, "parts", "body.tex")).read() + open(os.path.join(M, "parts", "discussion_outline.tex")).read() + "\n" + orig[i_dec:]
s0, e0 = orig.index("\\section{Introduction}"), i_gm
s1, e1 = out.index("\\section{Introduction}"), out.index(sep + "\\section{General Method}")
assert orig[s0:e0] == out[s1:e1], "Introduction changed"
open(os.path.join(M, "manuscript_revised.tex"), "w").write(out)
print("assembled; Introduction verbatim")
