// 소비자가 + 버튼을 누르고, 수량을 조절할 수 있는 상품 위젯
import 'package:flutter/material.dart';

class ProductListScreen extends StatelessWidget {
  const ProductListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Product List'),
      ),
      body: ListView(
        padding: EdgeInsets.all(16),
        children: [
          ProductCard(
            imageUrl: 'asset/images/menu_image.png',
            productName: '소금빵',
            price: 2800,
            stock: 4,
            discount: '20%',
          ),
          SizedBox(height: 16),
          ProductCard(
            imageUrl: 'asset/images/menu_image2.png',
            productName: '생크림 크로와상',
            price: 2800,
            stock: 4,
            discount: '20%',
          ),
        ],
      ),
    );
  }
}

class ProductCard extends StatefulWidget {
  final String imageUrl;
  final String productName;
  final int price;
  final int stock;
  final String discount;

  const ProductCard({
    super.key,
    required this.imageUrl,
    required this.productName,
    required this.price,
    required this.stock,
    required this.discount,
  });

  @override
  _ProductCardState createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  int? _quantity;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                // 상품 이미지
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    widget.imageUrl,
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                // 할인 배지
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      widget.discount,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                // + 버튼 또는 개수 조정 UI
                if (_quantity == null)
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _quantity = 1;
                        });
                      },
                      child: Container(
                        height: 50,
                        width: 50,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.add,
                          color: Colors.orange,
                        ),
                      ),
                    ),
                  )
                else
                  Positioned(
                    bottom: 8, // 이미지 위에서 세로 위치 설정
                    right: 8, // 좌우 중앙 계산
                    child: Container(
                      width: MediaQuery.of(context).size.width * 0.9 - 2 * 8,
                      height: 50, // 높이를 초기 + 버튼과 동일하게 고정
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: Icon(Icons.remove, color: Colors.orange),
                            onPressed: () {
                              setState(() {
                                if (_quantity! > 1) {
                                  _quantity = _quantity! - 1;
                                } else {
                                  _quantity = null;
                                }
                              });
                            },
                          ),
                          Text(
                            '$_quantity',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.add, color: Colors.orange),
                            onPressed: () {
                              setState(() {
                                _quantity = _quantity! + 1;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 8),
            // 상품 이름
            Text(
              widget.productName,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 4),
            // 가격과 재고
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${widget.price}원',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${widget.stock}개 남았어요',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
