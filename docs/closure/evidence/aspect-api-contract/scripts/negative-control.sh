#!/usr/bin/env bash
# Proves the comparers can fail: plants a wrong method, a wrong path, an extra body key and a missing required key
# in a throwaway tree under <work-dir>, and shows each is reported. Touches nothing in the repo.
# Usage: bash negative-control.sh <work-dir> <abs-path-of-this-scripts-dir>
set -eu
W=$1
S=$2
rm -rf "$W/neg"
mkdir -p "$W/neg/backend/src/x" "$W/neg/mobile/lib" "$W/neg/admin-web/src"
cat > "$W/neg/backend/src/x/x.controller.ts" <<'EOF'
import { Body, Controller, Get, Post } from '@nestjs/common';
import { CreateThingDto } from './create-thing.dto';

@Controller('api/v1/things')
export class ThingsController {
  @Post()
  create(@Body() dto: CreateThingDto) {
    return dto;
  }

  @Get(':id')
  findOne() {
    return {};
  }
}
EOF
cat > "$W/neg/backend/src/x/create-thing.dto.ts" <<'EOF'
export class CreateThingDto {
  @IsString()
  title!: string;

  @IsOptional()
  note?: string;
}
EOF
cat > "$W/neg/mobile/lib/things_api.dart" <<'EOF'
class ThingsApi {
  Future<void> good(c) async {
    await c.postJson('/api/v1/things', {'title': 'a', 'note': 'b'});
  }

  Future<void> extraKey(c) async {
    await c.postJson('/api/v1/things', {'title': 'a', 'colour': 'red'});
  }

  Future<void> missingRequired(c) async {
    await c.postJson('/api/v1/things', {'note': 'b'});
  }

  Future<void> wrongMethod(c) async {
    await c.patchJson('/api/v1/things/$id', {});
  }

  Future<void> wrongPath(c) async {
    await c.getJson('/api/v1/thingz/$id');
  }
}
EOF
echo '{"methods":{},"notCall":[]}' > "$W/neg/overrides.json"
echo '[]' > "$W/neg/manual.json"
echo '[]' > "$W/neg/admin.json"
node "$S/extract-backend.mjs" "$W/neg" > "$W/neg/backend.json"
node "$S/extract-mobile.mjs" "$W/neg" > "$W/neg/mobile.json"
echo '== routes (expect 1 method mismatch, 1 no-route) =='
node "$S/compare-routes.mjs" "$W/neg/backend.json" "$W/neg/mobile.json" "$W/neg/admin.json" "$W/neg/manual.json" "$W/neg/overrides.json" | sed -n 1,12p
echo '== bodies (expect extra=[colour] and requiredNotSent=[title]) =='
node "$S/check-bodies.mjs" "$W/neg" "$W/neg/backend.json" "$W/neg/mobile.json" "$W/neg/overrides.json" | sed -n 1,5p
