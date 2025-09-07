# backend/card/serializers.py
from rest_framework import serializers
from .models import Card, CardShare, CardView

class CardSerializer(serializers.ModelSerializer):
    share_url = serializers.SerializerMethodField()
    is_share_valid = serializers.SerializerMethodField()
    
    class Meta:
        model = Card
        fields = [
            'id', 'full_name', 'job_title', 'company', 'email', 'phone',
            'website', 'address', 'bio', 'share_token', 'is_public',
            'share_enabled', 'share_expires_at', 'created_at', 'updated_at',
            'share_url', 'is_share_valid'
        ]
        read_only_fields = ('share_token', 'created_at', 'updated_at')
    
    def get_share_url(self, obj):
        return obj.get_share_url()
    
    def get_is_share_valid(self, obj):
        return obj.is_share_valid()


class PublicCardSerializer(serializers.ModelSerializer):
    """Serializer for public card data (excludes sensitive fields)"""
    
    class Meta:
        model = Card
        fields = [
            'full_name', 'job_title', 'company', 'email', 'phone',
            'website', 'address', 'bio', 'created_at'
        ]


class CardShareSerializer(serializers.ModelSerializer):
    class Meta:
        model = CardShare
        fields = '__all__'


class CardViewSerializer(serializers.ModelSerializer):
    class Meta:
        model = CardView
        fields = '__all__'