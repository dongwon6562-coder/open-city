import sys,mmap,struct
f=open(sys.argv[1],'r+b'); m=mmap.mmap(f.fileno(),0); a=struct.pack('<II',0,1007); n=0; i=m.find(a)
while i>=0:
    # platform, gpu 다음 12칸 안에 msl 20400이 있을 때만
    if struct.pack('<I',20400) in m[i+8:i+72]: m[i+4:i+8]=struct.pack('<I',1005); n+=1
    i=m.find(a,i+4)
print('고친 재질',n)
