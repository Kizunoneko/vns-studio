const fs = require('fs');
const path = require('path');

/* 仓库根目录探测：可能直接是当前目录，也可能是 gitsite/ */
function repoDir(){
  if (fs.existsSync(path.join('gitsite', 'README.md'))) return 'gitsite';
  if (fs.existsSync('README.md')) return '.';
  return 'gitsite';
}

const pkg = JSON.parse(fs.readFileSync(path.join('desktop', 'package.json'), 'utf8'));
const version = pkg.version;
const short = version.replace(/\.0$/, '');
const file = 'VNS-Studio-Setup-' + version + '.exe';
const today = new Date().toISOString().slice(0, 10);

const dir = repoDir();
const readmePath = path.join(dir, 'README.md');
if (!fs.existsSync(readmePath)) {
  console.log('README not found at ' + readmePath + ', skipped');
  process.exit(0);
}
let md = fs.readFileSync(readmePath, 'utf8');
md = md.replace(/- 当前版本：\*\*v[0-9.]+\*\*（[^）]*）/g, '- 当前版本：**v' + short + '**（' + today + '）');
md = md.replace(/VNS-Studio-Setup-[0-9.]+\.exe/g, file);
fs.writeFileSync(readmePath, md, 'utf8');
console.log('README (' + dir + ') -> v' + short + ' / ' + file);
