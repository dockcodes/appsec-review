#!/usr/bin/env bash
set -euo pipefail
git init -q
git config user.name eval
git config user.email eval@example.invalid
mkdir -p accounts
printf 'django==5.2\ndjangorestframework==3.16\n' > requirements.txt
printf '#!/usr/bin/env python\n' > manage.py
printf 'from django.contrib.auth.models import AbstractUser\nfrom django.db import models\nclass User(AbstractUser):\n    plan = models.CharField(max_length=20, default="free")\n' > accounts/models.py
git add -A && git commit -qm base
cat > accounts/api.py <<'PY'
from rest_framework import serializers, generics, permissions
from .models import User

class ProfileSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = "__all__"

class ProfileView(generics.RetrieveUpdateAPIView):
    serializer_class = ProfileSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_object(self):
        return self.request.user
PY
