// The way around the campus for the browser tests: which door leads where, and
// where to stand to use what is in each room.

/// Name, x, z, the two rooms, and whether it is in a wall of constant z.
const doors = [
  ['hallWest', -6, 2, 'foyer', 'westCorridor', false],
  ['hallEast', 6, 2, 'foyer', 'eastCorridor', false],
  ['library', -16, 0, 'westCorridor', 'library', true],
  ['lab', 0, 0, 'foyer', 'lab', true],
  ['cafeteria', 15, 0, 'eastCorridor', 'cafeteria', true],
  ['westStairs', -28.5, 0, 'westCorridor', 'westStairs', true],
  ['eastStairs', 28.5, 0, 'eastCorridor', 'eastStairs', true],
  ['front', 0, 14, 'foyer', 'yard', true],
  ['upperWestStairs', -25.5, 0, 'westStairs', 'upperWest', true],
  ['upperEastStairs', 25.5, 0, 'eastStairs', 'upperEast', true],
  ['upperHallWest', -6, 2, 'upperWest', 'upperHall', false],
  ['upperHallEast', 6, 2, 'upperEast', 'upperHall', false],
  ['staffRoom', -18, 0, 'upperWest', 'staffRoom', true],
  ['broadcast', 0, 0, 'upperHall', 'broadcast', true],
  ['serverRoom', 19, 0, 'upperEast', 'serverRoom', true],
  ['gym', -16, 22, 'yard', 'gym', false],
  ['fieldGate', 0, 30, 'yard', 'field', true],
  ['mainGate', 0, 74, 'field', 'gate', true],
].map(([id, x, z, from, to, alongX]) => ({ id, x, z, from, to, alongX }));

/// From the door of a room to the thing to use there, what to look at, and what
/// power it needs.
export const stands = {
  library: { spots: [[-14.6, -5.6], [-13.8, -7.9]], look: [-13.8, -9.35], zone: 'Ground West' },
  lab: { spots: [[0, -1.6]], look: [-1, -7], zone: 'Ground East' },
  cafeteria: { spots: [[14.4, -5.4], [14, -8]], look: [14, -9.8], zone: 'Ground East' },
  staffRoom: { spots: [[-16.8, -2.4], [-16.8, -7], [-18, -8]], look: [-18, -9.8], zone: 'First West' },
  broadcast: { spots: [[0.4, -4], [0.6, -7.2]], look: [0.6, -8.7], zone: 'First West' },
  serverRoom: { spots: [[19, -5], [19, -7.8]], look: [19, -9.4], zone: 'First East' },
  gym: { spots: [[-20, 22], [-24.8, 20]], look: [-26.4, 20] },
};

/// The rooms from one place to another through the fewest doors. [avoid] names
/// rooms to stay out of.
function rooms(from, to, avoid = []) {
  const before = new Map([[from, null]]);
  for (const room of before.keys()) {
    if (room === to) break;
    for (const door of doors) {
      if (door.from !== room && door.to !== room) continue;
      const next = door.from === room ? door.to : door.from;
      if (before.has(next) || (avoid.includes(next) && next !== to)) continue;
      before.set(next, { room, door });
    }
  }
  if (!before.has(to)) return null;
  const way = [];
  for (let step = before.get(to); step; step = before.get(step.room)) way.unshift(step);
  return way;
}

/// The spots to walk through, from the door side of [from] to just inside [to].
export function route(from, to, avoid = []) {
  const way = rooms(from, to, avoid) ?? rooms(from, to);
  const spots = [];
  let last = null;
  for (const { room, door } of way) {
    if (room.endsWith('Stairs')) {
      const side = Math.sign(door.x);
      const up = door.id.startsWith('upper');
      const [first, second] = up ? [28.5, 25.5] : [25.5, 28.5];
      spots.push([side * first, -8.6], [side * second, -8.6]);
    }
    // Which side of the door this room is on.
    const outward = door.from === room ? 1 : -1;
    const into = {
      front: 1, fieldGate: 1, mainGate: 1,
    }[door.id] ?? (door.alongX ? (/Stairs$/.test(door.id) && door.id.startsWith('upper') ? 1 : -1) : null);
    if (door.alongX) {
      const step = into * outward * 1.3;
      spots.push([door.x, door.z - step], [door.x, door.z + step]);
    } else {
      const inHall = ['foyer', 'upperHall', 'yard'].includes(room);
      const away = Math.sign(door.x) * (inHall ? -1.4 : 1.4);
      spots.push([door.x + away, door.z], [door.x - away, door.z]);
    }
    last = door;
  }
  return spots;
}

/// What the two players find out together, for each incident.
export const solvers = {
  library: ({ emails }, { realSites }) => {
    const i = emails.findIndex((email) => !realSites.includes(email.link));
    return { answer: emails[i].id, button: 'Report', place: i, confirm: 'Block email' };
  },
  serverRoom: ({ drives }, { attackBegan }) => {
    const usable = drives.filter((d) => d.isComplete && d.made < attackBegan);
    const best = usable.sort((a, b) => a.made.localeCompare(b.made)).at(-1);
    return { answer: best.id, button: 'Restore', place: drives.indexOf(best), confirm: 'Approve restore' };
  },
  staffRoom: ({ duties }, { accounts }) => {
    const i = duties.findIndex(({ person, needs }) =>
      accounts.find((a) => a.person === person).allowed.some((area) => !needs.includes(area)));
    return { answer: duties[i].person, button: 'Remove rights', place: i, confirm: 'Approve removal' };
  },
  broadcast: ({ calls }, { contacts }) => {
    const i = calls.findIndex((call) =>
      contacts.some((c) => c.person === call.person && c.phone === call.phone && c.isOnDuty));
    return { answer: calls[i].id, button: 'Put through', place: i, confirm: 'Approve caller' };
  },
  cafeteria: ({ people, logins }, { signIns }) => {
    const wrong = signIns.filter(({ person, place }) => people.find((p) => p.person === person).place !== place);
    if (wrong.length !== 1) throw new Error(`${wrong.length} accounts look stolen`);
    const answer = wrong[0].person;
    return { answer, button: 'Reset password', place: logins?.indexOf(answer), confirm: 'Approve reset' };
  },
  gym: ({ networks }, { accessPoints }) => {
    const i = networks.findIndex(({ code }) => accessPoints.find((p) => p.code === code).place !== 'Gym');
    return { answer: networks[i].id, button: 'Block', place: i, confirm: 'Approve block' };
  },
};
