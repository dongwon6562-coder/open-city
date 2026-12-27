# 출연진: 피부, 얼굴, 옷, 머리카락. bake.py가 읽는다.
_S=A+'skins/'; _1=X+'skins01/skins/'; _2=X+'skins02/skins/'
SKINS={k:(i,p) for i,(k,p) in enumerate({
 'm_c1':_S+'young_caucasian_male','m_c2':_S+'young_caucasian_male2','m_a':_S+'young_asian_male','m_b':_S+'young_african_male','m_c40':_S+'middleage_caucasian_male','m_b40':_S+'middleage_african_male','m_a40':_S+'middleage_asian_male','m_c70':_S+'old_caucasian_male',
 'f_c1':_S+'young_caucasian_female','f_e':_1+'onlytheghosts_young_eurasian_female','f_a':_S+'young_asian_female','f_b':_S+'young_african_female','f_c40':_S+'middleage_caucasian_female','f_b40':_S+'middleage_african_female','f_i':_1+'cutoff3d_indian_female_skin','f_c70':_S+'old_caucasian_female'}.items())}
FACES={
 'hero':dict(s='m',skin='m_a',race=(.4,.6,0),tone=2,weight=.44,d={'chin/chin-width-incr':.25,'nose/nose-point-up':.15,'cheek/l-cheek-bones-incr':.35,'chin/chin-jaw-drop-incr':.1},brow='eyebrow009'),
 'm0':dict(s='m',skin='m_c1',race=(1,0,0),tone=1,d={'head/head-oval':.3,'nose/nose-scale-vert-incr':.2}),
 'm1':dict(s='m',skin='m_c2',race=(1,0,0),tone=1,d={'head/head-square':.4,'chin/chin-width-incr':.4,'nose/nose-hump-incr':.4},brow='eyebrow009'),
 'm2':dict(s='m',skin='m_a',race=(0,1,0),tone=2,d={'head/head-round':.3}),
 'm3':dict(s='m',skin='m_b',race=(0,0,1),tone=4,d={'head/head-oval':.3},brow='eyebrow009'),
 'm4':dict(s='m',skin='m_b',race=(.35,0,.65),tone=4,d={'head/head-rectangular':.4,'nose/nose-scale-horiz-decr':.3}),
 'm5':dict(s='m',skin='m_c40',race=(1,0,0),tone=1,old=.35,weight=.6,d={'head/head-round':.3,'nose/nose-volume-incr':.3},brow='eyebrow009'),
 'm6':dict(s='m',skin='m_b40',race=(0,0,1),tone=4,old=.35,weight=.58,d={'head/head-square':.3}),
 'm7':dict(s='m',skin='m_a40',race=(.1,.9,0),tone=2,old=.35,d={'head/head-rectangular':.3}),
 'm8':dict(s='m',skin='m_c70',race=(1,0,0),tone=1,old=.8,d={'nose/nose-scale-vert-incr':.3}),
 'm9':dict(s='m',skin='m_c40',race=(.5,.1,.4),tone=3,old=.2,d={'head/head-diamond':.3,'nose/nose-hump-incr':.5},brow='eyebrow009'),
 'f0':dict(s='f',skin='f_c1',race=(1,0,0),tone=1,d={'head/head-oval':.5,'mouth/mouth-upperlip-volume-incr':.3},brow='eyebrow010'),
 'f1':dict(s='f',skin='f_e',race=(.5,.5,0),tone=1,d={'cheek/l-cheek-bones-incr':.3},brow='eyebrow010'),
 'f2':dict(s='f',skin='f_a',race=(0,1,0),tone=2,d={'head/head-oval':.3},brow='eyebrow010'),
 'f3':dict(s='f',skin='f_b',race=(0,0,1),tone=4,d={'head/head-oval':.3},brow='eyebrow010'),
 'f4':dict(s='f',skin='f_i',race=(.6,.3,.1),tone=3,d={'nose/nose-scale-vert-incr':.2},brow='eyebrow010'),
 'f5':dict(s='f',skin='f_c40',race=(1,0,0),tone=1,old=.35,weight=.56,d={'head/head-square':.2},brow='eyebrow010'),
 'f6':dict(s='f',skin='f_b40',race=(0,0,1),tone=4,old=.35,weight=.58,d={'head/head-round':.3},brow='eyebrow010'),
 'f7':dict(s='f',skin='f_c70',race=(1,0,0),tone=1,old=.8,d={},brow='eyebrow010'),
 'f8':dict(s='f',skin='f_c1',race=(.8,0,.2),tone=1,d={'head/head-diamond':.4,'nose/nose-point-up':.3,'mouth/mouth-lowerlip-volume-incr':.4},brow='eyebrow010')}
def _arm(n): # 소매 밑 살: 몸통과 팔 위쪽 n만큼(2 = 손목까지) 숨김
    def f(V,W,S):
        t=W[:,[1,13,15,16,0]].sum(1); B=S['B']; h=t>.5
        for q in (0,1):
            for b,k in ((7+q*2,0),(8+q*2,1)):
                a=B[b,:,3]; e=B[8+q*2,:,3] if k==0 else B[17+q,:,3]; u=((V-a)@(e-a))/((e-a)@(e-a)); h|=(W[:,b]>.4)&(u+k<n)
        return h
    return f
_leg=lambda V,W,S:(W[:,[0,3,4,5,6,13]].sum(1)>.3)&(V[:,1]>.13)
_up=lambda y:(lambda V,W,S:(W[:,[0,3,4,5,6,13]].sum(1)>.3)&(V[:,1]>y))
_wool=g1('pants01/clothes/*wool*'); _polo=g1('shirts01/clothes/*polo*'); _knit=g1('shirts01/clothes/*fisherman*'); _cami=g1('shirts01/clothes/*camisole*'); _suit=g1('suits01/clothes/*male_suit_tie*'); _fs=g1('suits01/clothes/*female_suit_2*'); _long=g1('skirts01/clothes/*long_full*'); _suit3=g1('suits01/clothes/*male_suit_3'); _dbl=g1('suits01/clothes/*_male_double*'); _shift=g1('dress01/clothes/*shift*'); _sun=g1('dress01/clothes/*camisole_dress*'); _flap=g1('dress01/clothes/*flapper*'); _lace=g1('skirts01/clothes/*lace_ruffle*'); _ank=g1('shoes01/clothes/*ankle_boots_female'); _rub=g1('shoes01/clothes/*_hero_boots_3'); _flat=g1('shoes01/clothes/*ballet_flats'); _boot=g1('shoes01/clothes/*boots_male')
CUT={'denim':(1.035,9)}
GEAR={'cloche':(g1('hats01/clothes/*cloche*'),'flat'),'fedora':(C+'fedora01','lum'),'specs':(g1('glasses01/clothes/*tbm*'),'flat')}
OFF={'coat':.010,'coat2':.010,'rain':.014,'dsuit':.0,'denim':.0,'shift':.002,'sun':.002,'flap':.002,'jacket':.006,'blouse':.006,'suit':.0,'fsuit':.0,'work':.0}
TOPS={
 'tee':('m',[(C+'male_casualsuit04',{(0,):(TOP,'tee','ao')})],None),
 'long':('m',[(C+'male_casualsuit02',{(1,):(TOP,'long','ao')})],None),
 'hood':('m',[(C+'male_casualsuit02',{(1,):(TOP,'long','ao')})],None),
 'shirt':('m',[(C+'male_casualsuit03',{(0,):(TOP,'shirt','lum')})],None),
 'jacket':('mf',[(C+'male_casualsuit05',{(0,1):(TOP,'jacket','lum'),(2,):(INNER,'jshirt','ao')})],None),
 'coat':('mf',[(_suit3,{(0,1,2,3,4,5,8,9,10,11):(TOP,'suit3','lum'),(7,13,14):(INNER,'collar3','lum')},'long')],None),
 'coat2':('mf',[(_dbl,{(1,2,3,4,5,6,7,8,9,10,11):(TOP,'dbl','lum'),(13,14,15,16):(INNER,'dblc','lum')},'long')],None),
 'hoodp':('mf',[(C+'male_casualsuit02',{(1,):(TOP,'long','ao')})],None),
 'rain':('mf',[(_dbl,{(1,2,3,4,5,6,7,8,9,10,11):(TOP,'slick','flat'),(13,14):(INNER,'dblc','lum')},'long')],None),
 'denim':('m',[(C+'male_casualsuit01',{():(TOP,'denim','lum')})],None),
 'dsuit':('m',[(_suit3,{(0,1,2,3,4,5,8,9,10,11):(TOP,'suit3','lum'),(7,13,14):(INNER,'collar3','lum'),(6,):(SHOES,'tie3','lum')})],None),
 'shift':('f',[(_shift,{():(TOP,'shift','ao')})],None),
 'sun':('f',[(_sun,{():(TOP,'sun','ao')})],None),
 'flap':('f',[(_flap,{():(TOP,'flap','ao')})],None),
 'polo':('m',[(_polo,{():(TOP,'polo','lum')})],_arm(.45)),
 'knit':('mf',[(_knit,{():(TOP,'knit','lum')})],_arm(1.85)),
 'suit':('m',[(_suit,{(4,5,6):(TOP,'suit','lum'),(3,):(INNER,'collar','lum'),(1,2):(SHOES,'tie','lum')})],None),
 'work':('m',[(C+'male_worksuit01',{(0,):(INNER,'wtee','lum'),(2,3,4,5):(LEGS,'work','lum')})],None),
 'ftee':('f',[(C+'female_casualsuit01',{(0,):(TOP,'ftee','ao')})],None),
 'blouse':('f',[(C+'female_elegantsuit01',{(1,):(TOP,'blouse','lum')})],None),
 'cami':('f',[(_cami,{():(TOP,'cami','ao')})],None),
 'fsuit':('f',[(_fs,{(0,1,2,3,4,5,8,9,10,11):(TOP,'fsuit','lum'),(6,7,13,14):(INNER,'fcollar','lum')})],None)}
_sn=(A+'clothes/shoes05',{(0,1):(SHOES,'sneak','lum'),(2,3):(ASIS,'sock','rgb')}); _lo=(A+'clothes/shoes01',{(0,1):(SHOES,'loaf','lum'),(2,3):(ASIS,'sock1','rgb')}); _fl=(_flat,{():(SHOES,'flat','lum')}); _bo=(_boot,{():(SHOES,'boot','lum')})
BOTTOMS={
 'denim':('m',[(C+'male_casualsuit01',{():(LEGS,'denimp','lum')}),_bo],(-1,1.035),None),
 'suit3':('m',[(_suit3,{(12,):(LEGS,'suit3p','lum')}),_lo],None,None),
 'rboot':('mf',[(C+'male_casualsuit06',{(1,):(LEGS,'jeans','lum')}),(_rub,{():(SHOES,'rubber','lum')})],.33,None),
 'legg':('f',[(C+'female_sportsuit01',{(1,):(LEGS,'legg','lum')}),_sn],None,None),
 'skater':('f',[(_lace,{():(LEGS,'skater','ao')}),(_ank,{():(SHOES,'ankle','lum')})],None,_up(.74)),
 'bare':('f',[_fl],None,_up(.60)),
 'bare2':('f',[_fl],None,_up(.47)),
 'jeans':('m',[(C+'male_casualsuit06',{(1,):(LEGS,'jeans','lum')}),_sn],None,None),
 'wool':('mf',[(_wool,{():(LEGS,'wool','lum')}),_lo],None,_leg),
 'boots':('m',[(C+'male_casualsuit04',{(1,):(LEGS,'jeans2','lum')}),_bo],None,None),
 'shorts':('m',[(C+'male_casualsuit06',{(1,):(LEGS,'jeans','lum')}),_sn],.50,None),
 'suit':('m',[(_suit,{(0,):(LEGS,'suitp','lum')}),_lo],None,None),
 'work':('m',[_bo],None,_leg),
 'fjeans':('f',[(C+'female_casualsuit01',{(1,):(LEGS,'fjeans','lum')}),_sn],None,None),
 'fshorts':('f',[(C+'female_casualsuit02',{(0,1):(LEGS,'fshorts','lum')}),_sn],None,None),
 'pencil':('f',[(C+'female_elegantsuit01',{(0,):(LEGS,'pencil','lum')}),_fl],None,_up(.62)),
 'long':('f',[(_long,{():(LEGS,'longsk','ao')}),_fl],None,_up(.5)),
 'fsuit':('f',[(_fs,{(12,):(LEGS,'fsuitp','lum')}),_fl],None,None)}
_h=A+'hair/'; _x=X+'hair01/hair/'
HAIRS={ # 이름: (성별, 폴더, 0, 0)
 'short02':('m',_h+'short02',0,0),'short01':('m',_h+'short01',0,0),'short04':('m',_h+'short04',0,0),'side':('m',g1('hair01/hair/*culturalibre_hair_02'),0,0),'afro':('mf',_h+'afro01',0,0),
 'bangs':('f',g1('hair01/hair/*blunt_bob_with_bangs'),0,0),'blunt':('f',g1('hair01/hair/toigo_blunt_bob'),0,0),'long01':('f',_h+'long01',0,0),'pony':('f',_h+'ponytail01',0,0),'braid':('f',_h+'braid01',0,0),
 'bun':('f',g1('hair01/hair/*hair_bun*'),0,0),'waves':('f',g1('hair01/hair/*culturalibre_hair_01'),0,0),'curlbob':('f',g1('hair01/hair/*curled_under_bob'),0,0)}
