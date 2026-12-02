import { mkdirSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { join } from 'node:path';

const directory = fileURLToPath(new URL('../game/assets/art/', import.meta.url));
mkdirSync(directory, { recursive: true });

const ink = '#27344e';
const dark = '#423657';
const paper = '#fff5dd';
const green = '#398472';
const paleGreen = '#a7d9ad';
const orange = '#ed7752';
const yellow = '#ffcf73';
const lavender = '#b39bdc';
const outline = ` stroke="${ink}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"`;

function path(d, fill, extra = '') {
  return `<path d="${d}" fill="${fill}"${extra}/>`;
}

function rect(x, y, w, h, r, fill, extra = '') {
  return `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${fill}"${extra}/>`;
}

function ellipse(x, y, rx, ry, fill, extra = '') {
  return `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="${fill}"${extra}/>`;
}

function circle(x, y, r, fill, extra = '') {
  return `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}"${extra}/>`;
}

function group(body, transform, extra = '') {
  return `<g transform="${transform}"${extra}>${body}</g>`;
}

function gradient(id, first, second, x = 0, y = 1) {
  return `<linearGradient id="${id}" x1="0" y1="0" x2="${x}" y2="${y}" gradientUnits="objectBoundingBox"><stop stop-color="${first}"/><stop offset="1" stop-color="${second}"/></linearGradient>`;
}

function save(name, width, height, body) {
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}">${body}</svg>\n`;
  writeFileSync(join(directory, `${name}.svg`), svg);
}

function star(x, y, scale, color) {
  return group(path('M0-24 Q7-6 25 0 7 7 0 25-7 7-25 0-7-6 0-24Z', color), `translate(${x} ${y}) scale(${scale})`);
}

function giga(expression = 'calm') {
  const greeting = expression === 'greet';
  const listening = expression === 'listen';
  const thinking = expression === 'think';
  const showing = expression === 'show';
  const cheering = expression === 'celebrate';
  const leftEar = path('M163 134C120 80 61 91 43 144c-20 59 18 137 75 149 32 6 60-18 75-48z', 'url(#ear)', outline)
    + path('M155 159c-30-34-68-33-78-2-15 42 14 100 49 105 16 3 30-7 41-22z', '#edb5c9')
    + path('M80 184q-2 37 23 56', 'none', ' stroke="#ffe1e2" stroke-width="7" stroke-linecap="round"');
  const rightEar = path('M347 134c43-54 102-43 120 10 20 59-18 137-75 149-32 6-60-18-75-48z', 'url(#ear)', outline)
    + path('M356 159c30-34 68-33 78-2 15 42-14 100-49 105-16 3-30-7-41-22z', '#edb5c9');
  const eyeOutline = ' stroke="#423657" stroke-width="7" stroke-linecap="round"';
  let eyes = ellipse(208, 195, 16, 21, paper) + ellipse(304, 195, 16, 21, paper)
    + ellipse(thinking ? 213 : 209, thinking ? 189 : 198, 8, 12, dark)
    + ellipse(thinking ? 310 : 305, thinking ? 189 : 198, 8, 12, dark)
    + circle(211, 193, 2.8, '#ffffff') + circle(307, 193, 2.8, '#ffffff');
  if (cheering) eyes = path('M194 196q15-23 29 0M288 196q15-23 29 0', 'none', eyeOutline);
  let decorations = '';
  if (greeting) decorations = path('M46 92l-14-14m25 4l-3-20M452 100l16-15', 'none', ' stroke="#f4a15f" stroke-width="7" stroke-linecap="round"');
  if (listening) decorations = path('M468 121q24 22 21 55m-5-68q31 28 28 70', 'none', ' stroke="#439482" stroke-width="5" stroke-linecap="round"');
  if (thinking) decorations = circle(422, 75, 10, yellow) + circle(447, 52, 14, yellow) + circle(473, 27, 19, yellow);
  if (showing) decorations = star(474, 224, .68, yellow);
  if (cheering) decorations = star(64, 91, 1.18, yellow) + star(428, 73, .9, orange) + star(459, 164, .56, yellow) + circle(96, 54, 5, '#fff3ba') + circle(392, 42, 6, green);
  const trunk = showing
    ? 'M243 218q-4 61 41 74 44 13 84-22 15-14 43-20 22-5 25-24 1-16-19-13-39 7-71 27-27 16-43-1l-17-22z'
    : 'M241 216c-2 31 3 63 25 78 24 17 65 7 71-23 4-19-8-31-24-24-10 4-5 17-17 18-12 1-16-18-11-48z';
  return `<defs>${gradient('skin', '#cfb7e9', '#9b84c9')}${gradient('ear', '#b9a1df', '#a187ca')}${gradient('bag', '#ffc778', '#ed8a4c')}</defs>`
    + ellipse(252, 469, 144, 19, '#27344e', ' opacity=".14"')
    + path('M332 378q39 34 62-2', 'none', ' stroke="#665487" stroke-width="10" stroke-linecap="round"')
    + path('M390 375q20-16 24 4-7 9-21 10z', '#8b71b7', outline)
    + path('M153 331q14-71 104-69 75 2 101 64l-4 99q-25 33-102 33-73-3-98-36z', 'url(#skin)', outline)
    + path('M178 412q-20 14-23 38 0 26 41 26 37 0 42-19 3-20-12-39zM288 419q-15 18-11 38 5 19 42 19 41 0 41-26-3-24-23-38z', '#bea3e2', outline)
    + path('M176 461v-7m14 10v-8m100 8v-8m14 7v-7', 'none', ' stroke="#f4d5e7" stroke-width="6" stroke-linecap="round"')
    + path('M204 311q28 74 112 114', 'none', ' stroke="#763f4c" stroke-width="24" stroke-linecap="round"')
    + path('M204 311q28 74 112 114', 'none', ' stroke="#f7b366" stroke-width="15" stroke-linecap="round"')
    + path('M179 326q-50 18-45 73 4 27 42 24l29-14q13-10 6-29z', 'url(#skin)', outline)
    + path('M326 333q50 18 45 73-4 27-42 24l-29-14q-13-10-6-29z', 'url(#skin)', outline)
    + group(rect(278, 381, 92, 64, 14, 'url(#bag)', outline)
      + path('M278 397q44 21 92 0', 'none', ' stroke="#b26547" stroke-width="4"')
      + rect(312, 405, 25, 23, 5, paper, ' stroke="#8a5b4b" stroke-width="3"')
      + path('M320 418l4 3 7-8', 'none', ' stroke="#8a5b4b" stroke-width="2" stroke-linecap="round"'), 'rotate(-7 320 413)')
    + group(leftEar, greeting || cheering ? 'rotate(13 146 197)' : listening ? 'rotate(7 146 197)' : 'translate(0 0)')
    + group(rightEar, listening || cheering ? 'rotate(-12 367 197)' : 'translate(0 0)')
    + path('M144 160Q154 95 219 91q93-27 136 42 23 34 15 88-8 60-55 80-41 19-91 16-47-2-70-24-40-38-10-133z', 'url(#skin)', outline)
    + path('M202 104q9-27 39-30m-13 20q14-25 43-19', 'none', ' stroke="#685587" stroke-width="5" stroke-linecap="round"')
    + path('M190 166q13-10 31-4m67-3q14-9 32 2', 'none', eyeOutline.replace('"7"', '"5"'))
    + eyes
    + ellipse(183, 224, 17, 9, '#eaa0b8') + ellipse(326, 223, 17, 9, '#eaa0b8')
    + path(cheering || greeting ? 'M210 249q12 24 37 18 15-5 18-18-28 9-55 0z' : 'M213 251q18 17 36 7', cheering || greeting ? dark : 'none', eyeOutline.replace('"7"', '"4.5"'))
    + path(trunk, 'url(#skin)', outline)
    + path('M257 244l12-2m-10 16l13-2', 'none', ' stroke="#846bb1" stroke-width="4" stroke-linecap="round"')
    + decorations;
}

for (const expression of ['calm', 'greet', 'listen', 'think', 'show', 'celebrate']) {
  save(expression === 'calm' ? 'giga' : `giga_${expression}`, 512, 512, giga(expression));
}

const stickerRing = circle(256, 267, 212, '#fff6de', ' stroke="#edb873" stroke-width="2"')
  + circle(256, 267, 197, 'none', ' stroke="#e7c286" stroke-width="2" stroke-dasharray="5 13"');
save('app_icon_source', 512, 512,
  `<defs>${gradient('iconSky', '#c3e8d6', '#78b7a1', .8, 1)}</defs>`
  + rect(0, 0, 512, 512, 0, 'url(#iconSky)') + stickerRing
  + group(giga('greet'), 'translate(53 48) scale(.80)')
  + star(422, 119, .88, '#e67751') + star(94, 374, .62, '#e67751'));

function cloud(x, y, scale, color = '#fff8e7') {
  return group(path('M9 38Q-6 38 1 26 5 16 19 17 23 0 44 0q19 0 24 12 21-7 30 11 14 0 15 9 0 8-11 8z', color), `translate(${x} ${y}) scale(${scale})`);
}

function ridge(y, fill, seed) {
  const offset = seed * 15;
  return path(`M0 ${y + 22} Q${155 + offset} ${y - 75} ${318 + offset} ${y + 9}T${592 + offset} ${y + 12}Q${782 + offset} ${y - 91} ${961 + offset} ${y - 7}T1280 ${y + 18}V720H0Z`, fill);
}

function tree(x, y, scale, shape = 'round') {
  const crown = shape === 'palm'
    ? path('M36 38Q49 1 94 9 73 17 49 48 72 24 119 52 84 45 59 60 88 56 105 90 76 70 55 72 61 85 69 106 45 103 36 76 7 94-23 80 3 72 21 62 2 57-21 63-7 37 21 47-1 21-14 16 23 10 36 38Z', '#579b75')
      + path('M34 64q30 43 24 141', 'none', ' stroke="#8c6a53" stroke-width="15" stroke-linecap="round"')
    : path('M42 28q12-43 62-19 30 15 24 49 26 16 12 43-13 29-54 26-28 22-59 0-49 0-49-37 0-25 27-31-2-27 37-31z', '#75b38a')
      + path('M56 62q41 7 60 35-23 0-41-13l-4 35-6 80H46l7-97z', '#7d7350')
      + path('M17 61q10-23 39-22m-31 54q12-12 18-12', 'none', ' stroke="#a7cf95" stroke-width="5" stroke-linecap="round"');
  return group(crown, `translate(${x} ${y}) scale(${scale})`);
}

function house(x, y, scale, wall = '#f8ca85', roof = '#bb6953') {
  return group(ellipse(89, 157, 112, 14, '#598266', ' opacity=".25"')
    + path('M0 73h183v79H8z', wall)
    + path('M-13 75 28 22Q68 24 93 0q41 23 74 22l31 53z', roof, ' stroke="#794c4e" stroke-width="3" stroke-linejoin="round"')
    + path('M5 64h177M18 52h154M28 40h134', 'none', ' stroke="#e5a177" stroke-width="3"')
    + rect(78, 95, 40, 57, 8, '#528371')
    + rect(22, 93, 33, 31, 3, '#615b6b') + rect(131, 93, 33, 31, 3, '#615b6b')
    + path('M38 94v28m109-28v28M23 108h31m78 0h30', 'none', ' stroke="#ffdeaa" stroke-width="2"')
    + path('M4 151h179m-103 12h38', 'none', ' stroke="#e6b480" stroke-width="8" stroke-linecap="round"'), `translate(${x} ${y}) scale(${scale})`);
}

function rice(x, y, scale, color = '#f6c96f') {
  return group(path('M0 0q7-43 15-75m-17 76q0-44-20-62m20 62q18-38 37-44', 'none', ' stroke="#5b8d55" stroke-width="3" stroke-linecap="round"')
    + ellipse(17, -68, 4, 12, color, ' transform="rotate(24 17 -68)"')
    + ellipse(18, -54, 4, 10, color, ' transform="rotate(35 18 -54)"')
    + ellipse(-19, -53, 4, 11, color, ' transform="rotate(-40 -19 -53)"')
    + ellipse(30, -39, 4, 11, color, ' transform="rotate(50 30 -39)"'), `translate(${x} ${y}) scale(${scale})`);
}

function flower(x, y, scale, petal = orange) {
  return group(path('M0 6v31m0-7q-9-11-17-7 5 12 17 12m1-12q7-11 16-8-2 11-16 14', 'none', ' stroke="#5c996b" stroke-width="3" stroke-linecap="round"')
    + path('M-5-8q-4-13 6-14 10 2 6 13 10-9 17-1 6 10-10 14 13 3 9 13-8 8-17-3 2 14-9 13-10-2-6-14-10 10-16 2-5-11 9-15-13-3-9-12 8-10 20 4z', petal)
    + circle(0, 2, 8, yellow), `translate(${x} ${y}) scale(${scale})`);
}

function stall(x, y, scale) {
  return group(rect(9, 56, 182, 93, 5, '#e6b082') + rect(14, 149, 172, 12, 4, '#946955')
    + rect(17, 65, 9, 94, 2, '#996953') + rect(174, 65, 9, 94, 2, '#996953')
    + rect(5, 105, 192, 28, 3, '#ba7755') + rect(22, 69, 154, 34, 4, '#fcdfa9')
    + path('M2 56 32 11h138l30 45v19H2z', '#f5dfaa')
    + path('M2 56 32 11h18L39 75H2zm67 0 8-45h21v64H69zm64-45h21l21 64h-35zm37 0 30 45v19h-7z', '#db755c')
    + circle(48, 98, 10, '#e88d5c') + circle(65, 96, 9, '#e6ab61') + circle(140, 97, 10, '#79a765') + circle(154, 98, 8, '#7cab6c'), `translate(${x} ${y}) scale(${scale})`);
}

function station(x, y, scale) {
  return group(rect(-15, 146, 252, 17, 5, '#b78967') + rect(0, 66, 222, 80, 3, '#f2d4a0')
    + path('M-16 72 35 27h153l50 45z', '#ba7758')
    + path('M72 62V34L111 0l39 34v28z', '#da9f76') + circle(111, 32, 16, paper)
    + path('M111 22v12l7 3', 'none', ' stroke="#80604e" stroke-width="2" stroke-linecap="round"')
    + path('M22 82h178v41H22z', '#8fb8a1') + path('M69 84v36m42-36v36m42-36v36', 'none', ' stroke="#f1d7ab" stroke-width="5"')
    + path('M-48 167h317m-329 15h343m-319-15v19m28-19v19m28-19v19m28-19v19m28-19v19m28-19v19m28-19v19m28-19v19m28-19v19m28-19v19m28-19v19', 'none', ' stroke="#9a8d71" stroke-width="4"'), `translate(${x} ${y}) scale(${scale})`);
}

const scenes = {
  village: {sky: ['#accfd0', '#faedbf'], ridges: ['#a1c1a6', '#7daf8f', '#91b68e'], field: '#91b677', path: '#edcd96', seed: 1, details: house(198, 310, .93) + house(963, 296, .92, '#f6cc93', '#bc745e') + house(1070, 348, .55) + tree(72, 229, .89, 'palm') + tree(1190, 260, .68, 'palm') + tree(873, 301, .55) + tree(407, 320, .43) + rice(201, 632, 1.6) + rice(248, 651, 1.25) + rice(1139, 633, 1.45)},
  taman: {sky: ['#b9d9d4', '#fff1c5'], ridges: ['#b0c9a5', '#8dbba4', '#a5c894'], field: '#a4c985', path: '#f7dba6', seed: 2, details: tree(90, 300, 1.15) + tree(1090, 275, 1.03) + path('M107 544Q130 408 249 414t133 133', 'none', ' stroke="#8a6855" stroke-width="13"') + path('M119 506q33-72 116-77 78 1 119 69', 'none', ' stroke="#edcf9b" stroke-width="9"') + flower(128, 583, 1.35) + flower(218, 597, .96, '#f7f5da') + flower(1129, 565, 1.19, '#f7f5da') + flower(1189, 543, .94)},
  pasar: {sky: ['#fac6a6', '#ffe9b9'], ridges: ['#d6bb9d', '#aebb9c', '#bfcd9a'], field: '#b7c388', path: '#efd2a0', seed: 3, details: house(57, 343, .55, '#e6be8a', '#a87462') + stall(190, 323, 1.08) + stall(950, 310, 1.25) + tree(1129, 251, .69, 'palm') + path('M37 313Q207 286 406 335M899 316q176-44 355-10', 'none', ' stroke="#8b695e" stroke-width="3"') + path('M80 307l48-3-16 28zm120 0 48 3-27 24zm115 13 47 6-27 22zm611-9 46-9-17 29zm100-17 46-5-21 27zm109-5 48 5-26 23z', '#e78f70')},
  kebun: {sky: ['#c1e0c4', '#fbeab8'], ridges: ['#b8cda1', '#86b496', '#9cbb77'], field: '#8eb373', path: '#ebd19c', seed: 4, details: tree(116, 260, 1.14) + tree(1034, 251, 1.13) + tree(294, 324, .7) + house(1169, 348, .46) + path('M16 579q149-67 326-54m-331 88q143-66 334-57m623-29q158-31 309 42m-333-8q142-26 334 44m-359-11q157-21 360 41', 'none', ' stroke="#699359" stroke-width="7" stroke-linecap="round"') + rice(102, 570, 1.2) + rice(176, 549, .86) + rice(1092, 553, 1.25) + rice(1189, 576, 1.38)},
  stasiun: {sky: ['#b9cfe1', '#f8e5cd'], ridges: ['#adbfc1', '#9bb7a7', '#a7baa0'], field: '#a4bb98', path: '#e3cca5', seed: 5, details: tree(118, 299, .91) + station(158, 338, 1.18) + station(959, 327, 1.07) + tree(1153, 284, .76) + path('M0 610q192-19 349-68m621 12q148 46 310 50M0 628q197-14 360-69m598 12q143 49 322 51', 'none', ' stroke="#8f8d75" stroke-width="5"')},
  rumah: {sky: ['#cfb9df', '#fce1bb'], ridges: ['#bdb6c7', '#abb5b4', '#b7b99b'], field: '#adb988', path: '#f0d19f', seed: 6, details: house(163, 280, 1.43, '#f8d59e', '#a96f72') + house(983, 354, .91, '#f7ca95', '#aa6e62') + house(1119, 335, .69, '#efd8a3', '#ad7577') + tree(73, 311, .72) + tree(960, 308, .68, 'palm') + flower(89, 574, 1.12, '#e9a7c0') + flower(258, 548, .84, '#f9f7dd') + flower(1137, 546, .92, '#e9a7c0')},
};

for (const [name, scene] of Object.entries(scenes)) {
  const { sky, ridges, field, path: trail, seed, details } = scene;
  let grasses = '';
  for (let i = 0; i < 44; i++) {
    const x = ((i * 197 + seed * 55) % 1280);
    const y = 511 + ((i * 59 + seed * 24) % 190);
    if (x > 420 && x < 916) continue;
    grasses += path(`M${x} ${y}q5-12 8-15m-6 15q-2-8-7-10`, 'none', ' stroke="#5d9469" opacity=".48" stroke-width="2.5" stroke-linecap="round"');
  }
  save(name, 1280, 720, `<defs>${gradient('sky', ...sky)}${gradient('foreground', '#fff6da', '#42695e')}</defs>`
    + rect(0, 0, 1280, 720, 0, 'url(#sky)')
    + circle(1011 - seed * 14, 129, 71, '#ffecd0', ' opacity=".65"')
    + circle(1011 - seed * 14, 129, 48, '#fff1bd')
    + cloud(98 + seed * 22, 98, 1.55) + cloud(1054, 168, .83) + cloud(484 + seed * 32, 60, .55, '#fff7e1')
    + ridge(325, ridges[0], seed) + ridge(379, ridges[1], -seed) + ridge(445, ridges[2], seed)
    + path('M0 507Q315 423 533 488q284 74 493-3 153-39 254-17v252H0z', field)
    + path('M725 452q-106 67-73 107 40 40 220 161H665Q483 606 550 548q49-39 127-96z', trail)
    + path('M718 456q-105 62-65 115m29 39q43 45 119 79', 'none', ' stroke="#fff4ce" stroke-width="3" stroke-linecap="round" opacity=".68"')
    + details + grasses + rect(0, 0, 1280, 720, 0, 'url(#foreground)', ' opacity=".07"'));
}

function person(hair, skin, shirt, accessory = '') {
  return path('M38 180q8-54 40-64h39q31 9 40 64z', shirt, outline)
    + path('M79 111v17q14 16 34 0v-17z', skin, outline)
    + ellipse(96, 76, 48, 54, skin, outline)
    + path('M46 76q-7-35 10-48 24-23 56-16 41 7 34 55-15-3-35-24-24 24-65 33z', hair, outline)
    + circle(80, 78, 4, ink) + circle(112, 78, 4, ink)
    + ellipse(71, 94, 7, 4, '#eb8990') + ellipse(121, 94, 7, 4, '#eb8990')
    + path('M85 94q11 12 22 0', 'none', ' stroke="#7e464c" stroke-width="4" stroke-linecap="round"')
    + accessory;
}

function book() {
  return path('M17 43q36-12 79 10 39-22 80-11v104q-44-8-80 15-45-20-79-14z', '#e57d66', outline)
    + path('M23 42q38-14 73 10 41-21 74-10v93q-40-7-74 15-35-19-73-13z', paper, outline)
    + path('M96 55v91m-59-84q24-5 47 8m-47 12q24-5 47 8m-47 12q24-5 47 8m24-39q26-15 49-12m-49 31q26-15 49-12m-49 31q26-15 49-12', 'none', ' stroke="#df9d7d" stroke-width="4" stroke-linecap="round"');
}

function bottle() {
  return path('M77 33h38v20l14 18q9 11 9 26v62q0 16-15 17H69q-15-1-15-17V97q0-15 9-26l14-18z', '#d6f1e6', outline)
    + rect(72, 23, 47, 20, 4, '#6f9fb3', outline)
    + path('M55 104q13-6 32 0 27 9 50-4v48H55z', paper)
    + path('M95 112q-18 21 0 26 18-5 0-26z', '#77afbc')
    + path('M66 87v25', 'none', ' stroke="#fff9eb" stroke-width="5" stroke-linecap="round"');
}

const vocabulary = {
  buku: book(),
  bola: circle(96, 96, 65, '#fae2a4', outline)
    + path('M83 74l27-3 18 25-13 24-31 1-16-24zm-47 25 21-19 11 17-14 30-12 1zm39-65 8 40 27-3 9-31q-22-13-44-6zm54 62 27-13 6 28-15 21-31-12zm-45 25 31-1 14 27q-12 10-29 13-14 1-25-3z', '#e6785f', outline),
  topi: path('M31 110q3-67 62-70 52-5 61 63l-58 26z', '#eda75d', outline)
    + path('M32 100q32 17 71 10 17-50-7-69m-1 3q-33 19-37 66', 'none', ' stroke="#bd7350" stroke-width="4"')
    + path('M33 110q48 18 113-8 77 25 10 42-60 15-123-34z', '#e97a57', outline)
    + ellipse(92, 40, 9, 6, '#e97a57', outline),
  sapi: path('M51 80q-30-1-29-27 18-5 37 13 17-19 40-19 22 0 38 19 21-19 35-7 4 22-25 25v36q-11 39-51 40-38 0-50-38z', '#fff1d5', outline)
    + path('M57 66q-16-9-19-25 17-2 28 15m65 2q12-16 28-13-3 17-18 22', '#e6bf89', outline)
    + path('M81 51q-30 4-36 35l2 24q33-20 37-9 27-37-3-50z', '#775e62')
    + ellipse(96, 126, 49, 26, '#e9a7b4', outline) + circle(64, 97, 5, ink) + circle(123, 97, 5, ink)
    + ellipse(73, 128, 5, 7, '#985d71') + ellipse(120, 128, 5, 7, '#985d71'),
  padi: group(rice(27, 143, 1.78) + rice(77, 153, 1.54) + rice(132, 159, 1.76), 'translate(12 7)')
    + path('M45 164q39 18 100-1', 'none', ' stroke="#a16f51" stroke-width="13" stroke-linecap="round"'),
  sepeda: circle(43, 124, 31, '#dcf0db', outline) + circle(151, 124, 31, '#dcf0db', outline)
    + path('M43 124 73 75l29 49H43zm29-48h61l-32 48m51 0-23-69 13-11h15m-97 29h28', 'none', ' stroke="#d8765d" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"')
    + path('M60 72h29m55-28h18m-60 80 12 16h12', 'none', ' stroke="#514258" stroke-width="7" stroke-linecap="round"'),
  apel: path('M92 65q-50-35-65 15-12 39 17 71 19 21 52 7 29 15 49-8 30-37 17-70-17-48-65-15z', '#e67d6b', outline)
    + path('M96 65q0-21 12-39', 'none', ' stroke="#714d4b" stroke-width="7" stroke-linecap="round"')
    + path('M101 46q24-28 52-14-13 26-52 14z', '#78ad78', outline)
    + path('M53 88q-13 16-6 35', 'none', ' stroke="#ffd4b8" stroke-width="7" stroke-linecap="round"'),
  ikan: path('M148 87l35-27v73l-35-26q-54 53-120 9l-15-13q11-21 33-32 57-28 102 16z', '#79b7c4', outline)
    + path('M72 69q13-30 47-22l-13 19m-32 56q15 22 42 17l-8-12m-27-32q8 22 29 11-15-14-29-11z', '#f0a66a', outline)
    + circle(46, 96, 6, ink) + path('M59 84q18 18 3 34', 'none', ' stroke="#527d96" stroke-width="4" stroke-linecap="round"'),
  ular: path('M25 135q25 15 46-2 12-13-6-33-18-20 5-31 12-5 27 11 10 26 43 19 22-5 21-24', 'none', ' stroke="#27344e" stroke-width="27" stroke-linecap="round"')
    + path('M25 135q25 15 46-2 12-13-6-33-18-20 5-31 12-5 27 11 10 26 43 19 22-5 21-24', 'none', ' stroke="#78ab76" stroke-width="18" stroke-linecap="round"')
    + ellipse(145, 61, 31, 19, '#99c480', outline) + circle(139, 58, 5, ink) + circle(157, 59, 5, ink)
    + path('M176 64l13 4m-2 6-5-7', 'none', ' stroke="#d77b79" stroke-width="4" stroke-linecap="round"'),
  emas: path('M32 125l19-35h54l20 35-15 22H42zm41-34 18-34h54l20 34-15 22H82zm34 47 12-29h45l17 29-12 17h-51z', '#e8a85b', outline)
    + path('M32 125h93l-15 22H42zm41-34h92l-15 22H82zm34 47h74l-12 17h-51z', '#f4bd62', outline)
    + path('M53 115l8-16h37m-6-18 7-15h36m-9 63 5-12h28', 'none', ' stroke="#ffe9ab" stroke-width="5" stroke-linecap="round"')
    + star(48, 52, .67, yellow) + star(161, 53, .43, yellow),
  obor: path('M82 96h30l-5 73H87z', '#a97a58', outline)
    + path('M75 96h44l-4 17H79z', '#f1ba6f', outline)
    + path('M95 27q-2 14 13 26 13 9 10 22 13-9 13-19 16 35-12 48-20 10-44-2-24-14-10-42 7 13 13 15-5-24 17-48z', '#e67e53', outline)
    + path('M98 66q-2 16 10 19 4 7-4 16-17 7-21-8 2-10 15-27z', '#ffce69'),
  meja: path('M43 98v57h14l8-56m63 0 7 56h14V98', '#b77f5b', outline)
    + path('M39 79 59 55h95l15 26-25 17H27z', '#f4bc7b', outline)
    + path('M27 87h142v18H27z', '#d19364', outline)
    + path('M53 79h85m-72-12h53', 'none', ' stroke="#d99f67" stroke-width="4" stroke-linecap="round"'),
  sapu: group(path('M91 19h12v94H91z', '#aa7d57', outline) + path('M83 105h27q3 22 23 59-40 20-75 0 19-29 25-59z', '#e8ba70', outline)
    + path('M77 120h41m-45 11h50m-36 5-8 26m17-26v30m11-29 8 25', 'none', ' stroke="#b07a55" stroke-width="4" stroke-linecap="round"'), 'rotate(28 96 96)'),
  batu: path('M33 144q-13-14 12-46l30-43q11-12 47-5 17 3 34 42l14 31q10 18-4 23-40 15-133-2z', '#a2abc0', outline)
    + path('M53 104l24-45q19-4 44-2l13 38-44 17z', '#c2c8d5')
    + path('M50 126q48 18 109 4', 'none', ' stroke="#7c859b" stroke-width="5" stroke-linecap="round"'),
  tas: path('M71 57V42q0-18 25-18 25 0 25 18v16', 'none', ' stroke="#493f5c" stroke-width="8"')
    + path('M48 151q-14-12-6-47l9-35q5-22 32-22h26q29 1 34 24l10 36q7 34-8 46-12 16-49 16-36 0-48-18z', '#ba9fdd', outline)
    + rect(61, 105, 69, 42, 12, '#f6b374', outline)
    + path('M64 118h64m-32 1v8', 'none', ' stroke="#785472" stroke-width="4" stroke-linecap="round"'),
  kuda: path('M53 66 50 35q19-7 35 19l24-4q10-19 32-21l-5 35q39 56 20 81-13 18-50 16-40 0-57-25-9-26 4-70z', '#c18a65', outline)
    + path('M58 63q20-41 63-12l9 36q-11 0-28-11L74 89q-13 10-23 7z', '#724f54', outline)
    + ellipse(111, 130, 49, 25, '#e8b388', outline) + circle(75, 99, 5, ink) + circle(125, 96, 5, ink)
    + ellipse(92, 133, 5, 7, '#946756') + ellipse(132, 131, 5, 7, '#946756'),
  roti: path('M40 88q-20-13-13-29 10-28 68-30 54-1 69 27 8 16-12 31v61q0 12-14 12H53q-13 0-13-12z', '#ba7957', outline)
    + path('M50 80q-18-10-12-19 12-22 58-22 45 0 58 23 4 9-12 18v62q0 8-8 8H58q-8 0-8-8z', '#f8d89d')
    + circle(68, 86, 3, '#deb580') + circle(116, 67, 3, '#deb580') + circle(98, 112, 4, '#deb580'),
  susu: bottle(),
  pita: path('M85 81Q48 33 22 60q-19 19 1 53 18 20 61-12l-30 47 23-4 12 17 12-54 15 54 12-17 24 4-31-49q40 34 60 9 17-35-6-54-27-22-62 26z', '#dc8eb1', outline)
    + path('M35 67q16 9 44 26m79-27q-16 8-44 26', 'none', ' stroke="#fbc4ce" stroke-width="7" stroke-linecap="round"')
    + rect(82, 77, 31, 30, 8, '#eea8b8', outline),
  bunga: flower(96, 87, 2.47, '#e691aa'),
  budi: person('#5e4857', '#d29b76', '#65a789', path('M91 139v40m12-39v40', 'none', ' stroke="#e5cda9" stroke-width="3"')),
  siti: person('#58465c', '#d7a07c', '#e78679', path('M48 91q-19 12-13 39l19 7 12-32m75-14q19 12 13 39l-19 7-12-32', '#58465c', outline) + star(55, 56, .5, yellow)),
  ibu: person('#5f4b60', '#c58f70', '#b18cce', path('M46 59Q53 4 97 5q40 1 49 53l3 62 22 27-29 36H54l-29-36 17-35zm50-22q-45 7-45 48 0 42 45 58 46-16 46-57 0-41-46-49z', '#a784c1', ' fill-rule="evenodd" stroke="#423657" stroke-width="5"')),
  daun: path('M43 146Q18 85 77 57q37-19 85-18-3 60-38 98-34 30-81 9z', '#87b87d', outline)
    + path('M36 160q31-37 96-88m-60 54-2-40m19 25 37-2m-22-19v-27', 'none', ' stroke="#4b8e68" stroke-width="5" stroke-linecap="round"'),
  bebek: path('M19 119q20 13 57 7 7-14 9-34-15-54 30-60 34-2 42 25 7 24-10 40l10 39q-16 26-54 27-65 2-84-44z', '#f7cc76', outline)
    + path('M151 66q24-8 31 6-3 11-33 16z', '#e98759', outline)
    + path('M70 132q27-36 59-21-4 34-42 38z', '#e8ad63', outline) + circle(131, 61, 5, ink),
  mata: path('M23 97q32-56 73-56 41 0 73 56-32 54-73 54-41 0-73-54z', '#fff6e6', outline)
    + circle(96, 96, 36, '#a8c9ac', outline) + circle(96, 96, 17, ink) + circle(105, 85, 6, '#fff6e6')
    + path('M37 70 28 55m37 0L61 39m89 31 9-15m-32 0 4-16', 'none', ' stroke="#27344e" stroke-width="5" stroke-linecap="round"'),
  enak: group(person('#565064', '#d7aa87', '#7fb99c'), 'translate(-16 -5) scale(.85)')
    + group(path('M30 68q-10-22 17-31 37-12 61 4 18 12 3 30v39H30z', '#c9875c', outline)
      + path('M36 65q-9-15 13-21 33-10 52 4 12 8 4 16v38H36z', '#ffe6a9')
      + path('M18 111q44 25 106 0-27 38-83 25z', '#81b6bc', outline), 'translate(72 66) scale(.82)')
    + star(149, 51, .71, yellow),
};

for (const [name, drawing] of Object.entries(vocabulary)) {
  save(name, 384, 384, group(drawing, 'scale(2)'));
}
