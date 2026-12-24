const inks: string[] = [
  '#285B76', '#693659', '#374888', '#293656', '#B54F45', '#715665', '#23665E', '#6F4686', '#795127'
]
const lights: string[] = [
  '#90C1BB', '#EF997E', '#B2B1ED', '#75A7D3', '#F4B890', '#DFAD8B', '#B7DB91', '#DF8DB8', '#F2C962'
]

function seed(label: string): number {
  let hash = 0
  for (let i = 0; i < label.length; i++) {
    hash = (hash * 31 + label.charCodeAt(i)) & 0x7fffffff
  }
  return hash
}

@Component
export struct Sleeve {
  label: string = ''
  portrait: boolean = false
  private hash: number = 0
  private tint: string = ''
  private light: string = ''

  aboutToAppear(): void {
    this.hash = seed(this.label)
    this.tint = inks[this.hash % inks.length]
    this.light = lights[this.hash % lights.length]
  }

  build() {
    Stack() {
      if (this.portrait) {
        Circle().width('90%').height('90%').fill('#29FFFFFF').position({ x: '10%', y: '-13%' })
        Circle().width('34%').height('34%').fill('#D6FFFFFF').position({ x: '33%', y: '22%' })
        Circle().width('76%').height('76%').fill('#D6FFFFFF').position({ x: '12%', y: '61%' })
      } else {
        Stack() {
          Circle().width('100%').height('100%').fill('#E6172139')
          ForEach([48, 61, 74, 87], (size: number) => {
            Circle().width(size + '%').height(size + '%').fill(Color.Transparent)
              .stroke(this.light).strokeWidth(0.7).opacity(0.32)
          }, (size: number) => size.toString())
          Circle().width('38%').height('38%').fill(this.light)
          Circle().width('11%').height('11%').fill(this.tint)
          Circle().width('5%').height('5%').fill(Color.White)
        }.width('74%').height('74%')
          .position({ x: (11 + this.hash % 17) + '%', y: (3 + this.hash % 21) + '%' })
      }
    }.width('100%').height('100%').clip(true)
      .linearGradient({ direction: GradientDirection.RightBottom, colors: [[this.light, 0], [this.tint, 1]] })
  }
}
