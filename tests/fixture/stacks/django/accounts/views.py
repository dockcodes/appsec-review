from django.shortcuts import get_object_or_404, redirect
from django.views.decorators.csrf import csrf_exempt
from rest_framework import viewsets
from rest_framework.permissions import AllowAny

from accounts.models import Invoice, User
from accounts.serializers import RegisterSerializer


class RegisterViewSet(viewsets.GenericViewSet):
    permission_classes = [AllowAny]
    serializer_class = RegisterSerializer


@csrf_exempt
def payment_callback(request):
    return redirect("/")


def invoice_detail(request, pk):
    invoice = get_object_or_404(Invoice, pk=pk)
    return invoice


def invoice_detail_scoped(request, pk):
    invoice = get_object_or_404(Invoice, pk=pk, account=request.user.account)
    return invoice


def user_search(request):
    users = User.objects.filter(**request.GET.dict())
    return users.order_by(request.GET.get("sort", "id"))


def user_search_safe(request):
    return User.objects.filter(username__icontains=request.GET.get("q", "")).order_by("username")


def signup(request):
    return User.objects.create(**request.POST.dict())


def top_customers(qs, region):
    return qs.extra(where=[f"region = '{region}'"])
