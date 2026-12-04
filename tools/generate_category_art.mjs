import { mkdirSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { join } from 'node:path';

const destination = fileURLToPath(new URL('../game/assets/art/', import.meta.url));
mkdirSync(destination, { recursive: true });
const ink = '#27344e';
const outline = ' stroke="#27344e" stroke-width="5.5" stroke-linejoin="round" stroke-linecap="round"';
const path = (d, fill, edge = outline) => `<path d="${d}" fill="${fill}"${edge}/>`;
const oval = (x, y, a, b, fill, edge = outline) =>
  `<ellipse cx="${x}" cy="${y}" rx="${a}" ry="${b}" fill="${fill}"${edge}/>`;
const circle = (x, y, r, fill, edge = outline) => oval(x, y, r, r, fill, edge);
const box = (x, y, w, h, r, fill, edge = outline) =>
  `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${fill}"${edge}/>`;
const line = (d, color = ink, width = 4) =>
  path(d, 'none', ` stroke="${color}" stroke-width="${width}" stroke-linecap="round" stroke-linejoin="round"`);
const face = (x, y, spread) =>
  circle(x - spread, y, 4.8, ink, '') + circle(x + spread, y, 4.8, ink, '')
  + line(`M${x-9},${y+12}q9 9 18 0`);
const art = {
  gajah: oval(58, 88, 38, 48, '#ba9be2') + oval(143, 88, 38, 48, '#ba9be2')
    + oval(56, 88, 22, 33, '#f0b4cd', '') + oval(145, 88, 22, 33, '#f0b4cd', '')
    + oval(100, 100, 52, 55, '#cbb2e8') + face(100, 88, 18)
    + path('M107 97q-6 30 10 40 17 12 34-3 9-16 19-10 10 11-10 32-29 23-60-2-12-12-19-53', '#cbb2e8')
    + oval(67, 111, 11, 6, '#eea6c6', '') + oval(132, 110, 11, 6, '#eea6c6', ''),
  kapal: path('M17 124h167l-22 37q-10 13-28 13H65q-29 0-48-50Z', '#de765d')
    + line('M99 126V32') + path('M96 34v75H38z', '#ffd17b')
    + path('M104 51v60h55z', '#9bd3e2') + line('M10 170q20 14 39 0m8 6q20 14 39 0m10 4q20 14 39 0m9-4q20 14 39 0', '#65aabc', 5),
  kelapa: oval(101, 103, 67, 73, '#865840') + oval(102, 101, 56, 61, '#d29161')
    + line('M82 43Q59 94 74 146M119 48q18 42 10 86', '#aa6c50', 6)
    + circle(89, 73, 7, '#674d41', '') + circle(106, 68, 7, '#674d41', '') + circle(104, 86, 7, '#674d41', '')
    + path('M108 30Q132 3 164 12q-11 28-56 18Z', '#8eb970'),
  lemari: box(34, 22, 132, 145, 12, '#cc8e65') + box(44, 35, 112, 124, 9, '#e7aa75')
    + line('M100 36v92M46 130h109M49 167v13m104-13v13')
    + circle(90, 91, 5, '#fff0a0', '') + circle(110, 91, 5, '#fff0a0', '') + line('M92 145h16', '#835940'),
  singa: path('M100 18q19-6 30 13 25-4 30 17 24 4 22 32 15 13 2 33 6 21-14 33-7 25-32 22-14 22-38 13-24 9-38-13-25 3-32-22-20-12-14-33-13-20 2-33-2-28 22-32 5-21 30-17 11-19 30-13Z', '#d7864d')
    + circle(61, 67, 17, '#f2ad64') + circle(139, 67, 17, '#f2ad64')
    + oval(100, 111, 51, 50, '#ffd189') + face(100, 101, 18)
    + path('M90 111q10-7 20 0l-10 9z', '#763e43', '') + line('M73 121l-15-4m69 4 15-4'),
  nyamuk: path('M97 106Q40 33 27 65q-14 43 65 52Z', '#c8e7ed')
    + path('M104 104q53-69 71-42 20 41-63 55Z', '#c8e7ed')
    + line('M91 112 60 138 47 162m47-33-2 37m15-52 30 25 12 23m-45-28 11 29')
    + oval(100, 125, 15, 34, '#8468a5') + circle(100, 92, 18, '#a68bc6')
    + circle(105, 88, 4, ink, '') + line('M111 100l32 10m-49-32-13-18m23 16 8-18'),
  penyu: oval(47, 131, 20, 11, '#91c38c') + oval(72, 145, 19, 12, '#91c38c')
    + oval(130, 143, 21, 12, '#91c38c') + oval(149, 91, 26, 23, '#a8cf96')
    + path('M31 120q1-62 67-65 59 8 60 65-57 24-127 0Z', '#72a37e')
    + path('M97 66l24 19-7 27-29 1-16-25Z', '#c5cb83') + line('M69 88 46 85m39 28-13 17m42-18 23 16')
    + circle(156, 86, 4, ink, '') + line('M155 100q8 3 14-2'),
  ayam: oval(92, 117, 55, 48, '#fff1dc') + path('M48 118q-29-13-23-33 22 3 38 23', '#f5ceac')
    + path('M117 64q-5-20 9-23 6-17 18-7 13-8 17 8-1 17-17 23Z', '#e57b6e')
    + circle(132, 83, 29, '#fff1dc') + path('M150 80l33 10-32 14Z', '#f2b459')
    + circle(138, 79, 5, ink, '') + path('M142 106q14 5 8 20-9 4-12-9Z', '#ee897d')
    + line('M80 160v19m-10 0h21m23-19v19m-10 0h20', '#805544'),
  wortel: path('M111 58q1-32 17-42 7 23-2 43 16-29 42-23-8 26-40 40Z', '#83b66a')
    + path('M84 63q23-17 50 8 15 11 4 32-22 42-85 73-20 7-15-12 12-77 46-101Z', '#f39954')
    + line('m86 87-18-4m34 25 17 7m-48 13-13-6', '#b86942', 5),
  bayam: path('M101 148Q38 144 34 97 36 73 61 73 48 29 86 20q21 1 24 29 24-25 49-9 31 18 5 54 18 15 3 34-20 23-66 20Z', '#81b76d')
    + line('M96 174q7-36 12-112m-5 60-47-24m49 10 38-30m-34 50 36-11', '#4b8157', 6),
  terong: path('M132 61q40 12 40 43-5 56-72 62-60 4-68-40 0-27 31-32 28-4 46-31Z', '#a589cd')
    + path('M108 62q5-21 32-24l-3-18 14-4 9 27q27 9 18 38-13-12-27-9l-20 12-3-13-23 6Z', '#84b481')
    + line('M52 130q8 18 30 18', '#d3b6e7', 7),
  sawi: path('M96 164Q49 156 36 124q-12-20 10-32-12-44 20-53 19-20 33 5 22-43 47-20 25 17 13 52 23 1 22 26-1 43-69 62Z', '#a3c987')
    + path('M103 174q-9-36-53-70 37 14 53 35-8-50 3-95 11 47 8 88 19-35 53-51-37 37-52 92Z', '#e1e9a6', ''),
  pisang: path('M46 74Q63 150 139 127q23-8 37-43 8-15 14 1-3 53-55 75-67 29-103-31-13-25-4-55Z', '#f4bf55')
    + path('M53 46q5 60 69 68 27 3 50-18 14-5 9 8-28 42-77 39-53-5-69-47-11-28 0-50Z', '#ffe27f')
    + box(30, 38, 22, 28, 7, '#87a868') + line('M43 80q6 29 34 42', '#fff1a6', 6),
  jeruk: circle(101, 110, 68, '#f4a656') + path('M100 45Q116 9 166 24q-8 32-66 21Z', '#8ab76d')
    + line('M100 44q-9-19-6-29', '#705441', 6)
    + circle(139, 108, 4, '#d78449', '') + circle(153, 127, 3, '#d78449', '') + circle(134, 135, 4, '#d78449', '')
    + line('M52 110q0-18 15-30', '#ffd386', 8),
  nanas: path('M99 75Q58 59 54 31q26 7 39 24-12-33 6-51 15 18 12 48 15-26 37-28-1 36-43 51Z', '#86b572')
    + oval(100, 125, 52, 61, '#f2bd62') + line('M63 92l75 64m-83-42 63 58m-39-99 67 61m-9-47-74 69m84-45-62 60m39-97-68 62', '#a96f46', 4),
};

const tones = {
  merah: ['#dd5b62','#f99d99'], biru: ['#499bdd','#a4d9fa'], kuning: ['#f3bd42','#fff1a5'],
  hijau: ['#5eb783','#b2e4b9'], ungu: ['#9461c7','#cfadeb'],
};
for (const [name,[color,shine]] of Object.entries(tones)) {
  art[`warna_${name}`] =
    path('M42 79q20-9 23-30 12-25 33-13 17 8 35 1 25-4 22 23 1 12 22 24 18 15 0 36-20 16-24 31-16 25-42 6-15-13-37 3-21 11-29-11-2-16-18-22-31-18-9-39Z',
      color, ' stroke="#fffefb" stroke-width="14" stroke-linejoin="round"')
    + line('M61 87q3-21 26-29', shine, 9) + circle(67, 111, 5, shine, '');
}

for (const [name, body] of Object.entries(art)) {
  writeFileSync(join(destination, `${name}.svg`),
    `<svg xmlns="http://www.w3.org/2000/svg" width="320" height="320" viewBox="0 0 200 200">${body}</svg>\n`);
}
