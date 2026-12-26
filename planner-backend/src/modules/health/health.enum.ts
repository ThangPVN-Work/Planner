export enum HealthRoute {
  BASE = 'health',
  LIVE = 'live',
  READY = 'ready',
}

export enum HealthSwagger {
  TAG = 'Health',
  LIVE_SUMMARY = 'Kiểm tra process NestJS đang chạy',
  READY_SUMMARY = 'Kiểm tra MongoDB và Redis sẵn sàng',
}

export enum HealthStatus {
  OK = 'ok',
}

export enum HealthDependencyState {
  UP = 'up',
}

export enum HealthErrorMessage {
  MONGODB_NOT_READY = 'MongoDB is not ready',
}

export enum RedisClientStatus {
  WAIT = 'wait',
}
