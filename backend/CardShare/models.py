from django.db import models

from card.models import Card

class CardShare(models.Model):
    card = models.ForeignKey(Card, on_delete=models.CASCADE, related_name='shares')
    shared_via = models.CharField(max_length=50, default='direct_link')
    share_source = models.CharField(max_length=100, blank=True)
    share_campaign = models.CharField(max_length=100, blank=True)
    ip_address = models.GenericIPAddressField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        ordering = ['-created_at']