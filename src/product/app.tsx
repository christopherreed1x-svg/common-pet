import type { Address } from "viem";
import { PawPrint } from "lucide-react";
import { CommonPet0416Abi, CommonPet0416Address } from "../contracts";
import { chain, publicClient } from "../lib/chain";
import { G, P, T, day, many, same, who, Pic, type Act, type Ctx, type Product, type View } from "../studio/kit";

const address = CommonPet0416Address[chain.id];
const load = (user: Address, at: bigint) => publicClient.readContract({ address: address!, abi: CommonPet0416Abi, functionName: "look", args: [user, at], authorizationList: undefined });
type Data = Awaited<ReturnType<typeof load>>;
const sample: Data = { time: T, pages: 1n, beasts: 34n, feeds: 412n, treats: 58n, mine: 34n, fed: false, treated: false, my: { id: 34n, owner: P(1), name: "Biscuit", xp: 260n, streak: 6n, lastDay: 1n, speed: 4n, strength: 7n, wit: 3n }, top: [
  { id: 34n, owner: P(1), name: "Biscuit", xp: 260n, streak: 6n, lastDay: 1n, speed: 4n, strength: 7n, wit: 3n }, { id: 33n, owner: P(2), name: "Sir Hops", xp: 620n, streak: 19n, lastDay: 1n, speed: 14n, strength: 6n, wit: 9n }, { id: 32n, owner: P(3), name: "Mimi", xp: 90n, streak: 2n, lastDay: 1n, speed: 2n, strength: 2n, wit: 5n }] };
const levelOf = (xp: number) => { let level = 1; while (level < 50 && xp >= 10 * level * (level + 1)) level++; return level; };
/** The same little beast at three ages, in its own colour. */
function Beast({ id, level, name }: { id: number; level: number; name: string }) {
  return <div className="beast"><Pic grid={[3, 1]} at={level < 4 ? 0 : level < 7 ? 1 : 2} turn={id % 6 * 55} label={name + ", level " + level} /></div>;
}

function view({ d, me }: Ctx<Data>): View {
  const mine = d.mine ? d.my : undefined, level = mine ? levelOf(Number(mine.xp)) : 1, from = 10 * (level - 1) * level, to = 10 * level * (level + 1);
  const feed = (train: number, label: string): Act => ({ label, done: "Yum! It’s growing", method: "feed", args: () => [train] });
  return {
    scene: <Beast id={Number(mine?.id ?? d.beasts + 1n)} level={level} name={mine?.name ?? "Your beast"} />,
    stats: mine ? [["Level", String(level)], ["Days in a row", String(mine.streak)], ["Next level in", to - Number(mine.xp) + " points"]] : [["Beasts", String(d.beasts)], ["Meals", String(d.feeds)], ["Treats", String(d.treats)]],
    title: !mine ? "Adopt your beast" : d.fed ? mine.name + " is full" : mine.name + " is hungry",
    text: !mine ? "It’s free. Give it a name and look after it every day." : d.fed ? (d.treated ? "Come back tomorrow." : "Come back tomorrow, or send a treat to a friend’s beast below.") : "Pick what to train while it eats.",
    acts: mine ? (d.fed ? [] : [feed(0, "Feed and run"), feed(1, "Feed and lift"), feed(2, "Feed and read")]) : [{ label: "Adopt a beast", done: "Welcome home", method: "adopt", fields: [{ key: "name", label: "Its name", kind: "text", hint: "Biscuit" }], args: (f) => [f.text("name")] }],
    extra: mine && <section className="panel"><h2>What it’s good at</h2>{([["Speed", mine.speed], ["Strength", mine.strength], ["Wit", mine.wit]] as const).map(([label, value]) => <div key={label}><div className="line"><span>{label}</span><b>{String(value)}</b></div><div className="bar"><i style={{ width: Math.min(100, Number(value) * 5) + "%" }} /></div></div>)}
      <p className="small">{Number(mine.xp) - from} of {to - from} points to level {level + 1}</p></section>,
    list: { title: "The neighbourhood", empty: "No beasts yet. Yours can be the first.", cards: d.top.map((b) => ({ id: String(b.id), title: b.name, value: "Level " + levelOf(Number(b.xp)), note: who(b.owner, me) + " · " + many(b.streak, "day") + " in a row", art: <Beast id={Number(b.id)} level={levelOf(Number(b.xp))} name={b.name} />,
      acts: [!same(b.owner, me) && !d.treated && { label: "Send a treat", done: "Treat sent", method: "treat", args: () => [b.id], spend: G(5), say: "5 G$ goes straight to " + b.name + "’s owner." }] })) },
  };
}

export const product: Product<Data> = { address, abi: CommonPet0416Abi, icon: PawPrint, load, sample, view,
  layout: [["toy",["scene","stats","next","extra"]],["box",["words","list","how"]]],
  how: [
  "Adopt a beast. It’s free, one for each wallet, and it’s an NFT.",
  "Feed it once a day. Days in a row give it more.",
  "Each feed trains one thing: speed, strength or wit.",
  "It grows at levels 2, 4, 7 and 10. The picture on Celo changes too.",
  "Send a treat to someone else’s beast: 5 G$ goes to its owner and the beast gets a boost."
] };
