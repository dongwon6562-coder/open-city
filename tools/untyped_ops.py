# 거리를 만드는 일꾼 스레드에서 도는 함수 안에 타입이 안 정해진 연산이 남았는지 찾는다 (README "일꾼 스레드와 엔진 고장")
# python3 tools/untyped_ops.py 기록파일…   기록은 tools/untyped_ops.patch를 넣어 빌드한 엔진을 LZ=1로 돌린 stderr
# ST|파일|함수|줄|연산 = 읽을 때 찾은 것 전부, FN|파일|함수|줄 = 일꾼이 실제로 돈 함수
import collections, sys
st, fn = set(), set()
for f in sys.argv[1:]:
    for l in open(f, errors='replace'):
        p = l.rstrip('\n').split('|')
        if p[0] == 'ST' and len(p) == 5: st.add(tuple(p[1:]))
        elif p[0] == 'FN' and len(p) == 4: fn.add((p[1], p[2]))
hit = collections.defaultdict(set)
for f, n, i, op in st:
    if (f, n) in fn and '/tests/' not in f: hit[f, int(i)].add(op)
for k in sorted(hit): print(k[0], k[1], ' '.join(sorted(hit[k])))
print('남은 줄', len(hit), ' 일꾼이 돈 함수', len(fn)); sys.exit(bool(hit))
