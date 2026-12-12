import json,glob,sys
d=sorted(glob.glob(sys.argv[1]))[-1]
rs=[json.load(open(f)) for f in glob.glob(d+'/*/exercises/practice/*/.aider.results.json')]
n=len(rs); p1=sum(1 for r in rs if r.get('tests_outcomes') and r['tests_outcomes'][0]); p2=sum(1 for r in rs if r.get('tests_outcomes') and r['tests_outcomes'][-1])
wf=sum(1 for r in rs if r.get('num_malformed_responses',0)==0)
print('%s: %d/90  pass1 %d (%.0f%%)  pass2 %d (%.0f%%)  well-formed %.0f%%  avg %.0f s/task' % (d.split('--')[-1],n,p1,100.*p1/max(n,1),p2,100.*p2/max(n,1),100.*wf/max(n,1),sum(r.get('duration',0) for r in rs)/max(n,1)))
