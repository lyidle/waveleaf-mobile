import { request, cell } from '../common/Core'

export class Line {
  time: number
  text: string

  constructor(row: string) {
    const parts = row.split('\t')
    this.time = Number(parts[0])
    this.text = cell(parts[1])
  }
}

export function lines(raw: string): Line[] {
  const result = request('lyrics', raw)
  return result === '' ? [] : result.split('\n').map((row: string) => new Line(row))
}

export function lyricColor(palette: string, dark: boolean, active: boolean): ResourceColor {
  if (!/^[0-9a-fA-F]{6}(,[0-9a-fA-F]{6}){7}$/.test(palette)) {
    return active ? $r('app.color.primary') : $r('app.color.sub')
  }
  return '#' + palette.split(',')[(dark ? 4 : 0) + (active ? 0 : 1)]
}
