export interface DutyLoad { nurseId:string; hours:number; night:number; weekend:number; }
export function calculateFairness(loads:DutyLoad[]){
 if(!loads.length) return 100;
 const avg=loads.reduce((a,b)=>a+b.hours,0)/loads.length;
 const variance=loads.reduce((a,b)=>a+Math.abs(b.hours-avg),0)/(loads.length||1);
 return Math.max(0,Math.min(100,Math.round(100-(variance/(avg||1))*100)));
}
