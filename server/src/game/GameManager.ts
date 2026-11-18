import { Singleton } from '../common/common/base'
import { Logger, Inject, ApiFunc } from '../common'
import { MyServer } from '../common/core/MyServer'
import { Connection } from '../common/core/Connection'
import { getTime } from '../utils'
import PlayerManager from './PlayerManager'
import RoomManager from './RoomManager'

export class GameManager extends Singleton {
  static get Instance() {
    return super.GetInstance<GameManager>()
  }

  //日志
  @Inject
  logger: Logger

  // 数据库连接
  //   connection: Connection = createDBConnection()

  server: MyServer
  async init() {
    const server = new MyServer({ port: Number(process.env.XUBODANG_PORT || 9878) })
    this.server = server

    server
      .start()
      .then(() => {
        // symlinkCommon() //同步common文件夹
        console.log('服务启动！')
      })
      .catch((e) => {
        console.log('服务异常', e)
      })

    server.on('Connect', (connection: Connection) => {
      console.log(`${getTime()}来人|人数|${server.connections.size}`)
    })

    // 处理客户端关闭连接
    server.on('DisConnect', (connection: Connection) => {
      console.log(`${getTime()}走人|人数|${server.connections.size}`)
      if (connection.playerId) {
        const player = PlayerManager.Instance.getPlayerById(connection.playerId)
        if (!player || player.connection !== connection) return
        const rid = player.rid
        if (rid !== -1) RoomManager.Instance.leaveRoom(rid, player.id)
        PlayerManager.Instance.removePlayer(player.id)
        if (rid !== -1) {
          RoomManager.Instance.syncRooms()
          RoomManager.Instance.syncRoom(rid)
        }
      }
    })

    // 注册api
    // 登录注册
    server.setApi(ApiFunc.login, (connection: Connection, { player: playerInfo }) => {
      const current = PlayerManager.Instance.getPlayerById(connection.playerId)
      if (current && current.connection === connection) {
        current.nickname = playerInfo.nickname
        current.godname = playerInfo.godname
        if (current.rid !== -1) RoomManager.Instance.syncRoom(current.rid)
        return { state: current.state }
      }
      const previous = PlayerManager.Instance.getPlayerById(playerInfo.id)
      if (previous) {
        const rid = previous.rid
        if (rid !== -1) RoomManager.Instance.leaveRoom(rid, previous.id)
        previous.connection.playerId = undefined
        PlayerManager.Instance.removePlayer(previous.id)
        if (rid !== -1) {
          RoomManager.Instance.syncRooms()
          RoomManager.Instance.syncRoom(rid)
        }
      }
      const player = PlayerManager.Instance.createPlayer(connection, playerInfo)
      return { state: player.state }
    })
    server.setApi(ApiFunc.signIn, (connection: Connection) => {
      const player = PlayerManager.Instance.createPlayer(connection)
      const playerInfo = PlayerManager.Instance.getPlayerView(player)
      return {
        player: playerInfo,
      }
    })

    server.setApi(ApiFunc.RoomCreate, (connection: Connection, data) => {
      if (connection.playerId && PlayerManager.Instance.getPlayerById(connection.playerId)?.rid === -1) {
        const room = RoomManager.Instance.joinRoom(RoomManager.Instance.createRoom(data).id, connection.playerId)
        if (room) {
          RoomManager.Instance.syncRooms()
          return {
            room: RoomManager.Instance.getRoomView(room),
          }
        } else {
          throw new Error('ApiRoomCreate room不存在')
        }
      } else {
        throw new Error('ApiRoomCreate 玩家未登录')
      }
    })

    server.setApi(ApiFunc.RoomListByName, (connection: Connection, data) => {
      connection.sendMsg(ApiFunc.RoomList, {
        rooms: RoomManager.Instance.getRoomsView().filter((room) => room.roomName.includes(data.roomName || '')),
      })
    })

    server.setApi(ApiFunc.ApiRoomJoin, (connection: Connection, data) => {
      const { rid, pwd } = data
      const player = PlayerManager.Instance.getPlayerById(connection.playerId)
      const room = RoomManager.Instance.getRoomById(rid)
      if (!player || player.connection !== connection) return { error: '玩家未登录' }
      if (!room) return { error: '房间不存在' }
      if (room.pwd && pwd !== room.pwd) return { error: '密码错误' }
      if (player.rid === rid) return { room: RoomManager.Instance.getRoomView(room), error: '' }
      if (player.rid !== -1) return { error: '请先退出当前房间' }
      if (room.players.size >= 2 || room.turn > 0) return { error: '人数已满' }
      RoomManager.Instance.joinRoom(rid, player.id)
      RoomManager.Instance.syncRooms()
      RoomManager.Instance.syncRoom(rid)
      return { room: RoomManager.Instance.getRoomView(room), error: '' }
    })

    server.setApi(ApiFunc.ApiRoomLeave, (connection: Connection, data) => {
      if (connection.playerId) {
        const player = PlayerManager.Instance.getPlayerById(connection.playerId)
        if (player) {
          const rid = player.rid
          if (rid !== -1) {
            RoomManager.Instance.leaveRoom(rid, player.id)
            RoomManager.Instance.syncRooms()
            RoomManager.Instance.syncRoom(rid)
            return {}
          } else {
            throw new Error('ApiRoomLeave 玩家不在房间')
          }
        } else {
          throw new Error('ApiRoomLeave 玩家不存在')
        }
      } else {
        throw new Error('ApiRoomLeave 玩家未登录')
      }
    })

    // 房间内部消息
    // 选择角色
    server.setApi(ApiFunc.ApiChooseActor, (connection: Connection, data) => {
      if (connection.playerId) {
        const { actor } = data

        const player = PlayerManager.Instance.getPlayerById(connection.playerId)
        if (player) {
          // 记录
          player.actorName = actor

          const rid = player.rid
          if (rid !== -1) {
            // 通知房间内其他玩家
            RoomManager.Instance.syncRoom(rid)
            return {}
          } else {
            throw new Error('ApiRoomLeave 玩家不在房间')
          }
        } else {
          throw new Error('ApiRoomLeave 玩家不存在')
        }
      } else {
        throw new Error('ApiRoomLeave 玩家未登录')
      }
    })
    server.setApi(ApiFunc.enterGame, (connection: Connection, { actor }) =>
      this.relayRoomAction(connection, ApiFunc.ChooseActor, { actor }),
    )

    server.setApi(ApiFunc.ApiUseSkill, (connection: Connection, data) =>
      this.relayRoomAction(connection, ApiFunc.UseSkill, data),
    )

    server.setApi(ApiFunc.ApiRestart, (connection: Connection) =>
      this.relayRoomAction(connection, ApiFunc.Restart),
    )
  }

  private relayRoomAction(connection: Connection, api: ApiFunc, data?: object) {
    if (!connection.playerId) throw new Error('玩家未登录')
    const player = PlayerManager.Instance.getPlayerById(connection.playerId)
    if (!player) throw new Error('玩家不存在')
    const room = RoomManager.Instance.getRoomById(player.rid)
    if (!room) throw new Error('玩家不在房间')

    const payload = data ? { ...data, id: player.id } : {}
    for (const other of room.players) {
      if (other.id === player.id) continue
      other.connection.sendMsg(api, payload)
    }
    return {}
  }
}
