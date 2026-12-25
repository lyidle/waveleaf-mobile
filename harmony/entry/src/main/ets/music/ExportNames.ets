// Match the Android allocator on case-insensitive and Unicode-normalizing volumes.
function reserved(name: string): boolean {
  const stem = name.split('.')[0].trimEnd().toUpperCase()
  return /^(CON|PRN|AUX|NUL|CONIN\$|CONOUT\$|COM[1-9¹²³]|LPT[1-9¹²³])$/.test(stem)
}

export class ExportNames {
  private used = new Set<string>()
  private next = new Map<string, number>()

  take(input: string): string {
    const title = input.normalize('NFC').slice(0, 64).replace(/[\ud800-\udbff]$/, '')
      .replace(/[\x00-\x1f\x7f-\x9f\\/:*?"<>|]/g, '_').replace(/^[ .]+|[ .]+$/g, '')
    const base = !title.trim() ? '未命名' : reserved(title) ? '_' + title : title
    const key = base.toLowerCase()
    let n = this.next.get(key) ?? 1
    let name = ''
    do {
      name = base + (n === 1 ? '' : ' (' + n + ')') + '.lrc'
      n++
    } while (this.used.has(name.toLowerCase()))
    this.used.add(name.toLowerCase())
    this.next.set(key, n)
    return name
  }
}
