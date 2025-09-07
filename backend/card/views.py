from rest_framework import generics, status
from rest_framework.response import Response
from rest_framework.decorators import api_view
from django.http import HttpResponse
from django.shortcuts import get_object_or_404
import qrcode
import io
import base64
from .serializers import CardSerializer
from rest_framework import viewsets
from .models import Card, CardShare  # This will import CardShare from card.models

class CardViewSet(viewsets.ModelViewSet):
    queryset = Card.objects.all()
    serializer_class = CardSerializer

class CardListCreateView(generics.ListCreateAPIView):
    queryset = Card.objects.all()
    serializer_class = CardSerializer

class CardDetailView(generics.RetrieveUpdateDestroyAPIView):
    queryset = Card.objects.all()
    serializer_class = CardSerializer

@api_view(['POST'])
def track_card_share(request, card_id):
    """
    Track when a card is shared
    """
    try:
        card = get_object_or_404(Card, id=card_id)
        
        # Create a share record
        share = CardShare.objects.create(
            card=card,
            shared_via=request.data.get('shared_via', 'direct_link'),
            share_source=request.data.get('share_source', ''),
            share_campaign=request.data.get('share_campaign', ''),
            ip_address=get_client_ip(request)
        )
        
        return Response({
            'success': True,
            'share_id': share.id
        })
        
    except Card.DoesNotExist:
        return Response(
            {'error': 'Card not found'}, 
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        return Response(
            {'error': str(e)}, 
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

def get_client_ip(request):
    """Get client IP address from request"""
    x_forwarded_for = request.META.get('HTTP_X_FORWARDED_FOR')
    if x_forwarded_for:
        ip = x_forwarded_for.split(',')[0]
    else:
        ip = request.META.get('REMOTE_ADDR')
    return ip

@api_view(['GET'])
def generate_qr_code(request, card_id):
    """
    Generate QR code for a business card in vCard format
    """
    try:
        card = get_object_or_404(Card, id=card_id)
        
        # Generate vCard format
        vcard_data = f"""BEGIN:VCARD
VERSION:3.0
FN:{card.full_name}
ORG:{card.company}
TITLE:{card.job_title}
TEL:{card.phone}
EMAIL:{card.email}
URL:{card.website or ''}
ADR:;;{card.address or ''};;;;
NOTE:{card.bio or ''}
END:VCARD"""
        
        # Generate QR code
        qr = qrcode.QRCode(
            version=1,
            error_correction=qrcode.constants.ERROR_CORRECT_L,
            box_size=10,
            border=4,
        )
        qr.add_data(vcard_data)
        qr.make(fit=True)
        
        # Create QR code image
        img = qr.make_image(fill_color="black", back_color="white")
        
        # Convert to base64 for JSON response
        buffer = io.BytesIO()
        img.save(buffer, format='PNG')
        img_str = base64.b64encode(buffer.getvalue()).decode()
        
        return Response({
            'qr_code': f"data:image/png;base64,{img_str}",
            'vcard_data': vcard_data,
            'card': CardSerializer(card).data
        })
        
    except Card.DoesNotExist:
        return Response(
            {'error': 'Card not found'}, 
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        return Response(
            {'error': str(e)}, 
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def download_qr_code(request, card_id):
    """
    Download QR code as PNG image file
    """
    try:
        card = get_object_or_404(Card, id=card_id)
        
        # Generate vCard format
        vcard_data = f"""BEGIN:VCARD
VERSION:3.0
FN:{card.full_name}
ORG:{card.company}
TITLE:{card.job_title}
TEL:{card.phone}
EMAIL:{card.email}
URL:{card.website or ''}
ADR:;;{card.address or ''};;;;
NOTE:{card.bio or ''}
END:VCARD"""
        
        # Generate QR code
        qr = qrcode.QRCode(
            version=1,
            error_correction=qrcode.constants.ERROR_CORRECT_L,
            box_size=10,
            border=4,
        )
        qr.add_data(vcard_data)
        qr.make(fit=True)
        
        # Create QR code image
        img = qr.make_image(fill_color="black", back_color="white")
        
        # Prepare response
        response = HttpResponse(content_type="image/png")
        response['Content-Disposition'] = f'attachment; filename="{card.full_name}_qr.png"'
        img.save(response, "PNG")
        
        return response
        
    except Card.DoesNotExist:
        return Response(
            {'error': 'Card not found'}, 
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        return Response(
            {'error': str(e)}, 
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def download_vcard(request, card_id):
    """
    Download vCard file (.vcf)
    """
    try:
        card = get_object_or_404(Card, id=card_id)
        
        # Generate vCard format
        vcard_data = f"""BEGIN:VCARD
VERSION:3.0
FN:{card.full_name}
ORG:{card.company}
TITLE:{card.job_title}
TEL:{card.phone}
EMAIL:{card.email}
URL:{card.website or ''}
ADR:;;{card.address or ''};;;;
NOTE:{card.bio or ''}
END:VCARD"""
        
        # Prepare response
        response = HttpResponse(vcard_data, content_type="text/vcard")
        filename = f"{card.full_name.replace(' ', '_')}_contact.vcf"
        response['Content-Disposition'] = f'attachment; filename="{filename}"'
        
        return response
        
    except Card.DoesNotExist:
        return Response(
            {'error': 'Card not found'}, 
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        return Response(
            {'error': str(e)}, 
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_share_data(request, card_id):
    """
    Get all sharing data for a business card (text, vCard, QR code)
    """
    try:
        card = get_object_or_404(Card, id=card_id)
        
        # Generate share text
        share_text = f"""{card.full_name}
{card.job_title} at {card.company}

📧 {card.email}
📱 {card.phone}
🌐 {card.website or 'N/A'}
📍 {card.address or 'N/A'}

{card.bio or ''}

---
Shared via Digital Business Card"""
        
        # Generate vCard format
        vcard_data = f"""BEGIN:VCARD
VERSION:3.0
FN:{card.full_name}
ORG:{card.company}
TITLE:{card.job_title}
TEL:{card.phone}
EMAIL:{card.email}
URL:{card.website or ''}
ADR:;;{card.address or ''};;;;
NOTE:{card.bio or ''}
END:VCARD"""
        
        return Response({
            'card': CardSerializer(card).data,
            'share_text': share_text,
            'vcard_data': vcard_data,
            'qr_code_url': f"/cards/{card_id}/qr/",
            'qr_download_url': f"/cards/{card_id}/qr/download/",
            'vcard_download_url': f"/cards/{card_id}/vcard/download/"
        })
        
    except Card.DoesNotExist:
        return Response(
            {'error': 'Card not found'}, 
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        return Response(
            {'error': str(e)}, 
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )
    