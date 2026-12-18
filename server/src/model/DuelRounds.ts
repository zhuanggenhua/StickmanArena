import { randomUUID } from 'crypto'

// 仅维护房间内命令的归属和次序。战斗规则由两端按同一份数据执行。
export class DuelRounds {
  matchId = randomUUID()
  private turn = 1
  private readonly ready = new Set<string>()
  private readonly played = new Set<string>()
  private readonly restart = new Set<string>()

  reset() {
    this.matchId = randomUUID()
    this.turn = 1
    this.ready.clear()
    this.played.clear()
    this.restart.clear()
  }

  confirm(id: string, matchId: string) {
    if (matchId !== this.matchId || this.ready.has(id)) return false
    this.ready.add(id)
    return true
  }

  submit(id: string, matchId: string, turn: number) {
    if (matchId !== this.matchId || turn !== this.turn || this.ready.size !== 2 ||
        !this.ready.has(id) || this.played.has(id) || this.restart.size) return false
    this.played.add(id)
    if (this.played.size === 2) {
      this.played.clear()
      this.turn++
    }
    return true
  }

  rematch(id: string, matchId: string) {
    if (matchId !== this.matchId || !this.ready.has(id) || this.turn === 1 || this.played.size) return false
    this.restart.add(id)
    if (this.restart.size !== 2) return false
    this.reset()
    return true
  }
}
