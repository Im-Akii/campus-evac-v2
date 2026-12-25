// Solves the incidents indoors the way two players would, with what each of them
// is shown.
import { sleep } from './browser.mjs';
import { solvers, stands } from './campus.mjs';
import { reach } from './players.mjs';

/// The evacuee stands in front of what there is to use. Returns the target, the
/// warden's button, and the way back to the door.
export async function solve(mission, { first, evacuee, desk, shot = async () => {} }) {
  if (mission === 'lab') return lab(first, evacuee, desk);
  if (mission === 'cafeteria') return cafeteria(first, evacuee, desk);
  await evacuee.use();
  const view = await reach(first, 'evacuee', (v) => Object.values(v.evacuee).some(Array.isArray), 'the screen');
  await sleep(400);
  await shot();
  const solution = solvers[mission](view.evacuee, (await desk()).warden);
  await first.click(solution.button, solution.place);
  return { ...solution, back: [...stands[mission].spots].reverse().slice(1) };
}

/// Looks at the two busy computers, and isolates the one without a reason.
async function lab(first, evacuee, desk) {
  const { traffic } = (await desk()).warden;
  const busy = traffic.filter((row) => row.megabytes >= 50).map(({ id }) => id).sort();
  const at = {
    'PC-01': [[[-3.4, -1.6], [-4.7, -2.1]], [-5, -3.5]],
    'PC-02': [[[1.2, -1.6], [2.7, -2.1]], [3, -3.5]],
    'PC-03': [[[-1, -5.8], [-4.7, -6.6]], [-5, -8.2]],
    'PC-04': [[[-1, -5.8], [2.7, -6.6]], [3, -8.2]],
  };
  for (const id of busy) {
    const [spots, table] = at[id];
    await evacuee.walk(spots);
    await evacuee.face(...table);
    await first.press('KeyE');
    const view = await reach(first, 'evacuee', (v) => v.evacuee.computers?.some((c) => c.id === id), id);
    await sleep(300);
    const { activity } = view.evacuee.computers.find((c) => c.id === id);
    const guilty = /Nothing is running|No programs are open/.test(activity);
    if (guilty) await first.click(`Isolate ${id}`);
    else await first.press('KeyE');
    await sleep(200);
    if (guilty) {
      return { answer: id, confirm: 'Authorize isolation', back: [spots[0], [-1, -2], [0, -1.6]] };
    }
    await evacuee.walk([spots[0], [-1, -2]]);
  }
  throw new Error('No computer was guilty');
}

/// Reads the walking times, and revokes the badge that was too quick.
async function cafeteria(first, evacuee, desk) {
  await first.press('KeyE');
  const { routes } = (await reach(first, 'evacuee', (v) => v.evacuee.routes, 'the directory')).evacuee;
  await first.press('KeyE');
  const seen = Map.groupBy((await desk()).warden.sightings, (s) => s.badge);
  const [answer] = [...seen].find(([, [a, b]]) => {
    if (a.place === b.place) return false;
    const { seconds } = routes.find((r) => [r.from, r.to].includes(a.place) && [r.from, r.to].includes(b.place));
    return b.second - a.second < seconds;
  });
  await evacuee.walk([[9.4, -8.6], [8.1, -7]]);
  await evacuee.face(6.6, -6.9);
  await first.press('KeyE');
  const { badges } = (await reach(first, 'evacuee', (v) => v.evacuee.badges, 'the badges')).evacuee;
  await sleep(300);
  await first.click('Revoke', badges.findIndex((b) => b.id === answer));
  return { answer, confirm: 'Approve revocation', back: [[9.2, -5.2], [14.4, -5], [15, -1.6]] };
}
