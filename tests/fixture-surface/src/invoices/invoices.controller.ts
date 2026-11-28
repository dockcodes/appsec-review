import { Body, Controller, Delete, Get, Param, Post, UseGuards } from '@nestjs/common';
import { AuthGuard } from '@nestjs/passport';
import { Roles } from '../auth/roles.decorator';

@Controller('invoices')
@UseGuards(AuthGuard('jwt'))
export class InvoicesController {
  @Get(':id')
  findOne(@Param('id') id: string) {
    return { id };
  }

  @Post()
  @Roles('admin')
  create(@Body() dto: unknown) {
    return dto;
  }

  @Delete(':id')
  remove(@Param('id') id: string) {
    return { id };
  }
}
