import {test} from 'node:test';
import assert from 'node:assert/strict';
import vm from 'node:vm';
import {readFileSync} from 'node:fs';
import {asistio} from '../src/domain.js';
test('Supabase unique relation: object, null and compatibility array',()=>{
 assert.equal(asistio({llegadas:{id:1,demo:false}}),true);
 assert.equal(asistio({llegadas:null}),false);
 assert.equal(asistio({llegadas:{id:2,demo:true}}),false);
 assert.equal(asistio({llegadas:[{id:3,demo:false}]}),true);
});
test('three arrivals wait in order, 14 seconds each without interruption',async()=>{
 const nodes=new Map(),events=[],timers=new Map(),storage=new Map();let timerId=0,startPromise;
 const db={from(){let after=-1,latest=false;return {select(){return this},gt(k,v){after=v;return this},order(k,options){latest=options?.ascending===false;return this},async limit(n){return {data:latest?events.slice(-1):events.filter(e=>e.id>after).slice(0,n)}}};},channel(){return {on(){return this},subscribe(){return this}}},removeChannel(){}};
 const context=vm.createContext({document:{querySelector(s){if(!nodes.has(s))nodes.set(s,{textContent:''});return nodes.get(s);}},db,message(){},gate(start){startPromise=start();return startPromise;},setTimeout(fn,delay){timers.set(++timerId,{fn,delay});return timerId},clearTimeout(id){timers.delete(id)},setInterval(){return 1},clearInterval(){},sessionStorage:{getItem:k=>storage.get(k)??null,setItem:(k,v)=>storage.set(k,v)}});
 const source=readFileSync('src/pantalla.js','utf8').replace(/^import .*;\n/gm,'');vm.runInContext(source,context);await startPromise;
 const poll=()=>vm.runInContext('poll()',context);
 events.push({id:1,apellidos:'Primera',demo:false},{id:2,apellidos:'Segunda',demo:false});await poll();
 assert.match(nodes.get('#welcome').textContent,/Primera/);
 events.push({id:3,apellidos:'Tercera',demo:false});await poll();assert.match(nodes.get('#welcome').textContent,/Primera/);assert.equal(timers.size,1);
 function finish(){const [id,t]=timers.entries().next().value;assert.equal(t.delay,14000);timers.delete(id);t.fn();}
 finish();assert.match(nodes.get('#welcome').textContent,/Segunda/);assert.equal(storage.get('copphu-cursor'),'1');
 await poll();assert.match(nodes.get('#welcome').textContent,/Segunda/);
 finish();assert.match(nodes.get('#welcome').textContent,/Tercera/);
 finish();assert.equal(nodes.get('#welcome').textContent,'Bienvenidas, familias.');assert.equal(storage.get('copphu-cursor'),'3');assert.equal(timers.size,0);
});
