"""npz를 pack.gd가 읽는 날것으로 푼다"""
import numpy as np, os, sys
AN = os.environ.get('AN', '/tmp/an')
for n in sys.argv[1:] or 'cow horse deer stag dog bear boar wolf rabbit'.split():
    z = np.load(f'{AN}/{n}.npz'); z['piv'].astype('f4').tofile(f'{AN}/{n}.p')
    for L in range(3): np.concatenate([z[f'v{L}'], z[f'n{L}'], z[f'c{L}'][:, None], z[f'w{L}']], 1).astype('f4').tofile(f'{AN}/{n}{L}.v'); z[f't{L}'].astype('i4').tofile(f'{AN}/{n}{L}.i')
