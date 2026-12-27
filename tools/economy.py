"""Synthetic cohorts and cash flow model. Prices are a sensitivity proxy only."""
import numpy as np
import csv, math, re
from pathlib import Path
root=Path(__file__).resolve().parents[1]
src=(root/'src/server/Inventory.luau').read_text()
w=[int(x) for x in re.search(r'I.chances\s*=\s*\{([^}]+)',src)[1].split(',')]
assert sum(w)==10000
p=np.array(w)/10000
def cohort(pop,seed,policy,stress):
    rng=np.random.default_rng(seed)
    players=rng.multinomial(pop,[.45,.45,.10])
    stock=np.zeros(6,dtype=int)
    sinks=cr=made=wins=spent=removed=volume=initial=rift=0
    # Agent cohort micro-sample, tracked separately from global binomial model
    n=min(pop,5000)
    group=rng.choice(3,n,p=[.45,.45,.1])
    stash=np.zeros(n,dtype=int)
    first=np.zeros(n,dtype=int)
    wallet=np.zeros(n)
    trades=[]
    for day in range(1,91):
        games=players*np.array([1,3,8])*(2 if stress=='double' else 1)
        won=rng.binomial(games,[.42,.62,.79])
        rolls=won.sum()
        wins+=rolls
        cash=120*rolls+20*(games.sum()-rolls)
        cr+=cash
        drops=rng.multinomial(rolls,p)
        rift+=drops[-1]
        made+=rolls
        stock+=drops
        # Recycling and binding only. Transferring never consumes an item.
        factor=[.6,1.,1.4][policy]
        demand={'normal':1,'double':1,'slump':.5,'hoard':.25}[stress]
        retired=rng.binomial(stock,np.minimum(.95,np.array([.42,.27,.16,.075,.024,.011])*factor*demand))
        stock-=retired
        removed+=retired.sum()
        spent+=min(cr-spent,int((games.sum()*[36,62,85][policy])*demand))
        if day==1: initial=stock.sum()
        vol=rng.binomial(int(stock.sum()),.03*demand)
        volume+=vol
        price=100*demand*(pop/max(1,stock.sum()))**.6
        trades.append((price,vol))
        # Each sample has independent play and 6% daily churn
        active=rng.random(n)>.06
        count=np.array([1,3,8])[group]*active*(2 if stress=='double' else 1)
        wd=rng.binomial(count,np.array([.42,.62,.79])[group])
        wallet+=wd*12+(count-wd)*3
        first[(wallet>=45)&(first==0)]=day
        stash+=wd
        stash-=rng.binomial(stash,np.minimum(.95,.31*factor*demand*np.array([1,.9,.6])[group]))
        if day in (30,90):
            assert made-removed==stock.sum() and spent<=cr
            yield [pop,seed,policy,stress,day,made,removed,rift,cr,spent,cr-spent,round(stock.sum()/pop,3),
                   round(np.median([q[0] for q in trades[-7:]]),2),volume,
                   round(np.sort(stash)[-max(1,n//100):].sum()/max(1,stash.sum()),4),
                   int(np.median(first[(group==0)&(first>0)]))]
out=root/'reports'
out.mkdir(exist_ok=True)
with (out/'economy.csv').open('w',newline='') as f:
    a=csv.writer(f)
    a.writerow('dau seed policy scenario day issued retired riftborn credits_in credits_out delta_cr tradable_per_user price_proxy_median_7d simulated_volume top1_share new_player_days_to_45'.split())
    for pop in [1000,10000,100000]:
        for seed in [17,173,1703]:
            for policy in range(3):
                for stress in ['normal','double','slump','hoard']:
                    a.writerows(cohort(pop,seed,policy,stress))
for seed in [17,173,1703]:
    print(seed,np.random.default_rng(seed).multinomial(50000,p))
