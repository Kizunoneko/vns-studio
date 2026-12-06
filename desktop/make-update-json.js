/* 生成 update.json（桌面版更新清单），自动探测仓库根 */
const fs = require('fs');
const path = require('path');

function repoDir(){
  if (fs.existsSync(path.join('gitsite', 'README.md'))) return 'gitsite';
  if (fs.existsSync('README.md')) return '.';
  return 'gitsite';
}

const pkg = JSON.parse(fs.readFileSync(path.join('desktop', 'package.json'), 'utf8'));
const version = pkg.version;
const file = 'VNS-Studio-Setup-' + version + '.exe';

const manifest = {
  version: version,
  url: 'https://kizunoneko.github.io/vns-studio/downloads/' + file,
  fallback: 'https://raw.githubusercontent.com/Kizunoneko/vns-studio/main/downloads/' + file,
  page: 'https://github.com/Kizunoneko/vns-studio/releases',
  publishedAt: new Date().toISOString().slice(0, 10),
  notes: process.argv[2] || ''
};

const dir = repoDir();
fs.writeFileSync(path.join(dir, 'update.json'), JSON.stringify(manifest, null, 2) + '\n', 'utf8');
console.log('update.json (' + dir + ') -> ' + version);
