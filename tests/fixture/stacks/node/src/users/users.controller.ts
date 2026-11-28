import { Body, Controller, Param, Patch, Post, Req } from '@nestjs/common'
import { Public } from '../auth/public.decorator'
import { UsersService } from './users.service'

@Controller('users')
export class UsersController {
  constructor(private readonly users: UsersService) {}

  @Public()
  @Post('signup')
  signup(@Body() dto: CreateUserDto) {
    return this.users.create(dto)
  }

  @Patch(':id')
  update(@Param('id') id: string, @Req() req) {
    return this.users.repo.preload({ id, ...req.body })
  }
}
