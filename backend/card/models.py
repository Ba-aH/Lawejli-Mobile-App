from django.db import models
from django.core.validators import URLValidator, EmailValidator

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
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return f"{self.full_name} - {self.company}"

    class Meta:
        ordering = ['-created_at']
