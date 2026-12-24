import re,json,collections
from pool import rows
from wordfreq import zipf_frequency as z
STOP=set('''the be and of to a in have it you he for they not that we on with this I do as at she but from by will or say so all if one would about can which there more who when what up some other out no well because very just could than now then also into only any after where most should much how even may here many such down too still both own must while against though yes whole yet within whether upon although since until unless per etc ought shall nor whom whose whoever whatever whichever whenever wherever thus hence hereby onto via versus amid beneath anybody anyone anything anywhere everybody everyone everything everywhere somebody someone something somewhere somehow nobody none nothing nowhere neither either another each every few less least lot might myself yourself himself herself itself ourselves themselves my your his her its our their me him us them mine yours ours theirs oh okay ok hi hey bye mister sir ma'am madam dr mr mrs miss first second third two three four five six seven eight nine ten eleven twelve hundred thousand million billion zero once twice quite rather perhaps indeed otherwise therefore moreover furthermore nevertheless nonetheless however besides during through between under over along across around behind among without toward towards throughout despite except unlike like beyond instead ever never always often usually sometimes almost already again soon just maybe really actually else kind sort thing stuff way damn hell god shit fuck sex sexual distractor unspecified yen auto pant accomodate headquarter obligate frustrate misidentify maam continent's meanwhile whereas regarding concerning according accordingly be been is are am was were has had having did does done got'''.split())
FIX={'r�sum�':'résumé','caf�':'café','entr�e':'entrée','headquarter':'headquarters','pant':'pants','frustrate':'frustrated','yen':'','mister':''}
mine='''unwavering postpone inspect collaborate reimburse surpass scarce overwhelmed congested lucrative demolish eligible tentative mandatory exempt allocate reluctant feasible subsequent comply eventually
abundant acclaimed adverse affiliate alleviate amend apprehensive arbitrary audit boost breach bottleneck coincide commence concise consolidate contingency counterfeit cumbersome curb deteriorate discrepancy dispatch disrupt diversify duplicate embark envision exceed expedite fluctuate hazardous impede incentive intact lenient liable mitigate obsolete offset overhaul oversee predecessor proximity quota redundant relocate soar stagnant streamline
aberration acumen adept ameliorate astute auspicious autonomous averse burgeoning candid clandestine coerce compelling conducive conspicuous conundrum corroborate culminate curtail daunting deft deplete dilapidated discreet disseminate dwindle eclectic encroach encompass erratic exacerbate exemplary exorbitant forfeit formidable hinder immaculate impeccable imminent impartial inadvertently inundate jeopardize meticulous nascent novice ominous oust perpetual pinnacle plummet precarious preclude prolific rectify relinquish resilient seamless tantamount
accumulate acquire adjust agenda anticipate appliance appoint assemble assign authorize bankrupt brochure compensate competent complimentary component consult crucial delegate durable enclose endorse enthusiastic evaluate evacuate expire extend extinguish fragile gratitude implement itinerary launch merge negotiate obstacle occupy outstanding overtime perishable prohibit resign retrieve invoice souvenir colleague deposit refund luggage receipt
adjourn ascertain prerequisite revamp waive procrastinate complacent reciprocal ultimatum impasse apparel manuscript inferior stale edible contagious reckless saturate elicit vouch revert stringent plausible pertinent intermittent viable lapse liaison ambiguous sluggish proprietary acquisition subsidiary remuneration solicit tedious vigilant versatile volatile unanimous stipulate rigorous replenish reputable setback substantiate succinct superb surplus synthesize tactful testimonial thrive trivial turmoil unprecedented unveil vibrant withhold yield'''.split()
CE={'A1':1,'A2':2,'B1':3,'B2':4,'C1':5,'C2':6}
pool={}
for k,d in rows.items():
    if d['src']&{'TSL','NGSL'}: pool[k]=d
for w in mine: pool.setdefault(w,rows.get(w,{'w':w,'src':{'ADD'},'pos':[]}))
EASY600=set(); 
out=[]
b1=[z(d['w'],'en') for d in pool.values() if d.get('cefr')=='B1'];b2=[z(d['w'],'en') for d in pool.values() if d.get('cefr')=='B2']
q=lambda v,p:sorted(v)[int(len(v)*p)]
def ease(d):  # general frequency, plus a bonus for words frequent in TOEIC itself
    return z(d['w'],'en')+(0.35*(1-d['tsl']/1250) if 'tsl' in d else 0)
b1=q([ease(d) for d in pool.values() if d.get('cefr')=='B1'],.5);b2=q([ease(d) for d in pool.values() if d.get('cefr')=='B2'],.25)
for k,d in pool.items():
    w=FIX.get(d['w'],d['w'])
    if not w or k in STOP or d['w'] in STOP: 
        if d['w'] not in('headquarter','pant','frustrate'): continue
    e=ease(d);c=d.get('cefr')
    if c in('A1','A2'):t=500
    elif c=='B1':t=600 if e>=b1 else 730
    elif c=='B2':t=860 if e>=b2 else 990
    elif c:t=990 if e<4.2 else 860
    else:t=0
    out.append(dict(w=w,t=t,c=c,z=round(z(w,'en'),2),e=round(e,2),pos=sorted(set(d['pos'])),tsl=d.get('tsl')))
M={500:"café cart pants grocery cellphone smartphone wellness donut cheeseburger",
600:"e-book memo cancellation coupon coworker upcoming closet warehouse copier beverage briefcase newsletter developer photocopier buffet congratulation paycheck cashier overdue automobile incomplete renewal boardroom flyer showroom vacuum wireless yearly luncheon overview reopen airfare spokesperson businessperson overhead gasoline layout tech diner postage locker webpage shorten restroom stapler crane checkup paperback timer hallway homeowner salespeople unpaid appetizer broom doorman hacker unused homemade footwear cookbook handbook hiker pastry mini anytime meantime lightweight hurricane allergy wrinkle vanilla fragile notify provider subscribe preview shuttle lounge attendant inappropriate forum healthcare stereo storeroom workbook hardworking poorly",
730:"sincerely résumé technician shipment subscription inventory compact reschedule renovation dine attendee inconvenience banquet renovate recipient submission commuter advisor cartridge announcer headquarters stationery refreshment accommodate coordinate installation productivity relocate transaction machinery memorandum suite cater defect defective omit sightsee directory intern internship subscriber orientation efficiently administrator broker confidential finalize projector accomplishment sender cargo mandatory promotional quarterly unattended caterer outdated vendor coordinator inexperience reviewer purchaser realtor newsstand portfolio remodel auditorium login planner proofread recruiter stockholder workforce payroll premium locally recreational rehearse removal auction ongoing recruitment spam advertiser attorney hotline customize introductory mileage cosmetic founder fundraise placement renter repairperson walkway amenity chairperson charitable freelance rebate vacate cord counselor generator insert overcharge professionally refundable activate cordless deluxe dispatch economically adapter attire auditor housekeep layoff overpay pamphlet relocation ballroom enrollment outage overcrowd redesign trademark erase gymnasium incoming mower sedan sunscreen cleanliness contestant inefficient timeline videoconference frustrated reimburse shareholder tenant voucher designate courier tentative surpass overwhelmed congested extinguish perishable extinguisher telecommunication expiration cancellation",
990:"illogical vend morale recur habitual petition purser disgust foster paralegal stimulus toiletry abide by-law drastically restatement accord underlie liability density bias module insure acclaimed affiliate arbitrary contingency cumbersome curb lenient liable mitigate stagnant acumen ameliorate astute auspicious clandestine coerce conducive conspicuous conundrum corroborate culminate curtail deft deplete dilapidated discreet dwindle encroach erratic exacerbate exemplary exorbitant immaculate imminent inadvertently inundate ominous oust perpetual precarious preclude rectify seamless ascertain procrastinate complacent reciprocal ultimatum impasse stale contagious reckless saturate elicit vouch revert intermittent viable sluggish remuneration vigilant volatile unanimous rigorous replenish succinct synthesize unprecedented vibrant withhold condominium cumulative disruption franchise conglomerate acclaim chronic abortion_ hereby counterfeit concise offset overhaul intact intently"}
DROP=set("taker seeker conditioner reflexive abortion respondent unreal sewer_ dissatisfy".split())
T={w:t for t,ws in M.items() for w in ws.split()}
seen=set();L=[]
for x in out:
    w=x['w']
    if w in DROP or w.lower() in seen: continue
    seen.add(w.lower())
    x['w']={'congratulation':'congratulations','overcrowd':'overcrowded','insure':'insure'}.get(w,w)
    if x['t']==0: x['t']=T.get(w,860)
    L.append(x)
L.sort(key=lambda x:(x['t'],-x['e']))
if __name__=='__main__':
    c=collections.Counter(x['t'] for x in L);print(len(L),sorted(c.items()))
    json.dump(L,open('list.json','w'),ensure_ascii=False)
    for t in(500,600,730,860,990):
        v=[x['w'] for x in L if x['t']==t];print('\n##',t,' '.join(v[:45]),'...',' '.join(v[-45:]))
