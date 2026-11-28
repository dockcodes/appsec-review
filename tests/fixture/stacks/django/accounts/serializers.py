from django.contrib.auth.models import Group
from rest_framework import serializers

from accounts.models import Invitation, Role, User


class RegisterSerializer(serializers.ModelSerializer):
    role = serializers.PrimaryKeyRelatedField(queryset=Role.objects.all())
    is_staff = serializers.BooleanField(default=False)

    class Meta:
        model = User
        fields = ["username", "email", "password", "role", "is_staff"]


class ProfileSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = "__all__"


class InvitationSerializer(serializers.ModelSerializer):
    groups = serializers.PrimaryKeyRelatedField(queryset=Group.objects.all(), many=True)

    class Meta:
        model = Invitation
        exclude = ["token"]







class PublicUserSerializer(serializers.ModelSerializer):
    role = serializers.PrimaryKeyRelatedField(read_only=True)
    is_staff = serializers.BooleanField(read_only=True)

    class Meta:
        model = User
        fields = ["username", "role", "is_staff"]
        read_only_fields = ["role", "is_staff"]
