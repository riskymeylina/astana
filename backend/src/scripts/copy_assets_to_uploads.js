const fs = require('fs');
const path = require('path');

const repoRoot = path.resolve(__dirname, '../../../');
const assetsDir = path.join(repoRoot, 'assets', 'images');
const uploadsDir = path.join(repoRoot, 'backend', 'uploads', 'properties');
const ALLOWED_EXT = new Set(['.jpg', '.jpeg', '.png', '.webp']);

async function copyFiles() {
  try {
    if (!fs.existsSync(assetsDir)) {
      console.error('Folder assets/images tidak ditemukan:', assetsDir);
      process.exit(1);
    }

    if (!fs.existsSync(uploadsDir)) {
      fs.mkdirSync(uploadsDir, { recursive: true });
    }

    const entries = fs.readdirSync(assetsDir, { withFileTypes: true });
    let copied = 0;

    for (const entry of entries) {
      if (!entry.isFile()) continue;
      const ext = path.extname(entry.name).toLowerCase();
      if (!ALLOWED_EXT.has(ext)) continue;

      const src = path.join(assetsDir, entry.name);
      const dest = path.join(uploadsDir, entry.name);
      fs.copyFileSync(src, dest);
      copied += 1;
    }

    console.log(`Berhasil menyalin ${copied} file gambar ke ${uploadsDir}`);
  } catch (err) {
    console.error('Error copying assets:', err);
    process.exit(1);
  }
}

copyFiles();
