// Read-only interop check. Accept an already extracted export, never a live app database.
import assert from 'node:assert/strict'
import { lstatSync, readFileSync, realpathSync } from 'node:fs'
import { join } from 'node:path'
import { randomUUID } from 'node:crypto'

const utf8 = new TextDecoder('utf-8', { fatal: true })
const validId = value => typeof value === 'string' &&
    /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/.test(value)
const number = value => Number.isSafeInteger(value) && value >= 0
const label = text => typeof text === 'string' && text.trim().length > 0
const key = name => name.normalize('NFC').toLowerCase()

function verify(condition, issue) {
    if (!condition) throw new Error(issue)
}

function fields(row, allowed) {
    verify(row && typeof row === 'object' && !Array.isArray(row) &&
        Object.keys(row).every(name => allowed.includes(name)), '结构不符合版本 1 约定')
}

function read(root, file, limit) {
    let current = root
    const parts = file.split('/')
    for (const [index, part] of parts.entries()) {
        verify(label(part) && !/[\\:*?"<>|\x00-\x1f]|[. ]$/.test(part), '目录名或文件名不可用')
        current = join(current, part)
        const entry = lstatSync(current)
        verify(index + 1 === parts.length ? entry.isFile() && entry.size <= limit : entry.isDirectory(),
            '资料缺失、超出读取上限或含链接')
    }
    return utf8.decode(readFileSync(current))
}

function check(data, content) {
    fields(data, ['format', 'version', 'libraryId', 'revision', 'tracks', 'playlists'])
    verify(data.format === 'waveleaf.library' && data.version === 1, '产品或格式版本不匹配')
    verify(validId(data.libraryId) && number(data.revision), '缺少库标识或本地修订号')
    const ids = new Set()
    const paths = new Set()
    const unique = id => {
        verify(validId(id) && !ids.has(id), '记录标识不合法或重复')
        ids.add(id)
    }
    const verifyFile = (name, prefix, extension, limit) => {
        verify(typeof name === 'string' && name.startsWith(prefix) && name.endsWith(extension) &&
            !name.slice(prefix.length).includes('/') && !paths.has(key(name)), '文件引用重复或不在约定目录中')
        paths.add(key(name))
        content(name, limit)
    }
    verify(Array.isArray(data.tracks) && Array.isArray(data.playlists), '缺少歌曲或歌单')
    const tracks = new Set()
    for (const track of data.tracks) {
        fields(track, ['id', 'title', 'artist', 'album', 'durationMs', 'favorite', 'lyricsFile'])
        unique(track.id)
        tracks.add(track.id)
        verify([track.title, track.artist, track.album].every(label) &&
            number(track.durationMs) && typeof track.favorite === 'boolean', '曲目资料不完整')
        if ('lyricsFile' in track) verifyFile(track.lyricsFile, '歌词/', '.lrc', 512 * 1024)
    }
    for (const list of data.playlists) {
        fields(list, ['id', 'name', 'modifiedAt', 'tracks'])
        unique(list.id)
        verify(label(list.name) && number(list.modifiedAt) && Array.isArray(list.tracks), '歌单属性不完整')
        verify(list.tracks.every(id => tracks.has(id)) && new Set(list.tracks).size === list.tracks.length,
            '歌单中有缺失或重复的曲目')
    }
    return [data.tracks.length, data.playlists.length]
}
function sample(common) {
    const item = { id: randomUUID(), title: '第一首', artist: '甲', album: '合辑', durationMs: 1000,
        favorite: false, lyricsFile: '歌词/第一首.lrc' }
    const list = { id: randomUUID(), name: '通勤', modifiedAt: 1, tracks: [item.id] }
    const data = { ...common, tracks: [item], playlists: [list] }
    const bad = [
        { ...data, tracks: [] },
        { ...data, tracks: [item, item] },
        { ...data, playlists: [{ ...list, tracks: [item.id, item.id] }] },
        { ...data, tracks: [{ ...item, lyricsFile: '歌词/../其他.lrc' }] },
        { ...data, tracks: [{ ...item, uri: 'content://local' }] },
    ]
    return [data, bad]
}

const target = process.argv[2]
if (target === '--self-test') {
    const [data, bad] = sample({ format: 'waveleaf.library', version: 1, libraryId: randomUUID(), revision: 1 })
    assert.deepEqual(check(data, () => {}), [1, 1])
    for (const invalid of [...bad, { ...data, version: 2 }, { ...data, libraryId: 1 }])
        assert.throws(() => check(invalid, () => {}))
    console.log('waveleaf.library v1 checks passed')
} else if (!target || process.argv.length !== 3) {
    console.error('用法  node scripts/check/library.mjs <解压后的目录>')
    process.exitCode = 1
} else {
    try {
        const root = realpathSync(target)
        const data = JSON.parse(read(root, 'library.json', 32 * 1024 * 1024))
        const [a, b] = check(data, (file, limit) => read(root, file, limit))
        console.log('waveleaf.library v1 · 结构与引用检查通过', a, '首歌曲', b, '个歌单')
    } catch (error) {
        // Don't print the user's filenames, note text, lyrics, or library identifiers.
        console.error(error.code || error instanceof SyntaxError ? '无法读取资料，请检查路径和 UTF-8 编码' : error.message)
        process.exitCode = 1
    }
}
