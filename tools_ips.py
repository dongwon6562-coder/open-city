import json,sys
s=open(sys.argv[1]).read().split("\n",1); d=json.loads(s[1]); im=d["usedImages"]
for t in d["threads"]:
    if t.get("triggered"):
        print("# 꺼짐",t.get("name"),t.get("queue"))
        for f in t["frames"][:34]: print("#",im[f["imageIndex"]].get("name"),f.get("symbol",hex(f["imageOffset"]))[:150])
