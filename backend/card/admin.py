from django.contrib import admin
from .models import Card

@admin.register(Card)
class CardAdmin(admin.ModelAdmin):
    list_display = ('full_name', 'company', 'job_title', 'email')
    search_fields = ('full_name', 'company', 'email')
    list_filter = ('company', 'created_at')