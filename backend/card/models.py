# backend/card/models.py
from django.db import models
from django.core.validators import URLValidator, EmailValidator
import secrets
from django.utils import timezone

class Card(models.Model):
    full_name = models.CharField(max_length=100)
    job_title = models.CharField(max_length=100)
    company = models.CharField(max_length=100)
    email = models.EmailField(
        max_length=100,
        validators=[EmailValidator()],
        unique=True
    )
    phone = models.CharField(max_length=20)
    website = models.URLField(
        max_length=200,
        validators=[URLValidator()],
        blank=True,
        null=True
    )
    address = models.TextField(blank=True, null=True)
    bio = models.TextField(blank=True, null=True)
    
    # Sharing fields
    share_token = models.CharField(
        max_length=100,
        unique=True,
        blank=True,
        help_text="Unique token for sharing this card"
    )
    is_public = models.BooleanField(
        default=True,
        help_text="Whether this card can be accessed via share link"
    )
    share_enabled = models.BooleanField(
        default=True,
        help_text="Whether sharing is enabled for this card"
    )
    share_expires_at = models.DateTimeField(
        null=True,
        blank=True,
        help_text="When the share link expires (optional)"
    )
    
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def save(self, *args, **kwargs):
        if not self.share_token:
            self.share_token = self.generate_share_token()
        super().save(*args, **kwargs)

    def generate_share_token(self):
        """Generate a unique, secure share token"""
        return f"card_{secrets.token_urlsafe(32)}"

    def regenerate_share_token(self):
        """Regenerate share token for security"""
        self.share_token = self.generate_share_token()
        self.save(update_fields=['share_token'])
        return self.share_token

    def is_share_valid(self):
        """Check if share link is still valid"""
        if not self.share_enabled or not self.is_public:
            return False
        
        if self.share_expires_at and timezone.now() > self.share_expires_at:
            return False
            
        return True

    def get_share_url(self, base_url="https://yourapp.com"):
        """Get the complete share URL"""
        return f"{base_url}/card/{self.share_token}"

    def to_public_dict(self):
        """Return public data for sharing"""
        return {
            'id': self.id,
            'full_name': self.full_name,
            'job_title': self.job_title,
            'company': self.company,
            'email': self.email,
            'phone': self.phone,
            'website': self.website,
            'address': self.address,
            'bio': self.bio,
            'share_token': self.share_token,
            'created_at': self.created_at.isoformat() if self.created_at else None,
        }

    def generate_vcard(self):
        """Generate vCard format"""
        return f"""BEGIN:VCARD
VERSION:3.0
FN:{self.full_name}
ORG:{self.company}
TITLE:{self.job_title}
TEL:{self.phone}
EMAIL:{self.email}
URL:{self.website or ''}
ADR:;;{self.address or ''};;;;
NOTE:{self.bio or ''}
END:VCARD"""

    def __str__(self):
        return f"{self.full_name} - {self.company}"

    class Meta:
        ordering = ['-created_at']


class CardShare(models.Model):
    """Track card sharing analytics"""
    card = models.ForeignKey(Card, on_delete=models.CASCADE, related_name='shares')
    shared_at = models.DateTimeField(auto_now_add=True)
    shared_via = models.CharField(
        max_length=50,
        choices=[
            ('qr_code', 'QR Code'),
            ('direct_link', 'Direct Link'),
            ('social_media', 'Social Media'),
            ('email', 'Email'),
            ('sms', 'SMS'),
            ('nfc', 'NFC'),
        ],
        default='direct_link'
    )
    share_source = models.CharField(max_length=100, blank=True)
    share_campaign = models.CharField(max_length=100, blank=True)
    ip_address = models.GenericIPAddressField(null=True, blank=True)

    class Meta:
        ordering = ['-shared_at']


class CardView(models.Model):
    """Track card view analytics"""
    card = models.ForeignKey(Card, on_delete=models.CASCADE, related_name='views')
    viewed_at = models.DateTimeField(auto_now_add=True)
    ip_address = models.GenericIPAddressField(null=True, blank=True)
    user_agent = models.TextField(blank=True)
    referer = models.URLField(blank=True)
    utm_source = models.CharField(max_length=100, blank=True)
    utm_medium = models.CharField(max_length=100, blank=True)
    utm_campaign = models.CharField(max_length=100, blank=True)
    
    class Meta:
        ordering = ['-viewed_at']