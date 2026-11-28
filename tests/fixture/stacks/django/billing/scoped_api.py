from rest_framework import viewsets
from rest_framework.permissions import IsAuthenticated

from billing.models import Payment
from billing.serializers import PaymentSerializer


class ScopedPaymentViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated]
    queryset = Payment.objects.all()
    serializer_class = PaymentSerializer

    def get_queryset(self):
        return Payment.objects.filter(account=self.request.user.account)
